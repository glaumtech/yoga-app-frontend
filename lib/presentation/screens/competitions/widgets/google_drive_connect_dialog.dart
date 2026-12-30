import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/google_identity/google_code_client.dart';
import '../../../../data/models/google_drive_models.dart';
import '../../../../data/repositories/google_drive_api.dart';
import 'google_drive_connect_flow.dart';

/// How the dialog opens from the Google Drive section.
enum GoogleDriveDialogEntry {
  /// "Connect Google Drive": the backend decides (scenario A / B / C).
  connect,

  /// "Manage": the organizer's Drives for this competition.
  manage,

  /// "Reconnect": re-authorize the competition's current Google account.
  reconnect,
}

/// The "Connect Google Drive" modal. Returns the result when a Drive was
/// connected / chosen, or null when closed without changes.
Future<DriveFlowResult?> showGoogleDriveConnectDialog(
  BuildContext context, {
  int? competitionId,
  GoogleDriveDialogEntry entry = GoogleDriveDialogEntry.connect,
  int? reconnectConnectionId,
  required GoogleDriveApi repository,
  GoogleCodeClientFactory? codeClients,
}) {
  return showDialog<DriveFlowResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => GoogleDriveConnectDialog(
      flow: GoogleDriveConnectFlow(
        repository: repository,
        codeClients: codeClients ?? createGoogleCodeClientFactory(),
        competitionId: competitionId,
      ),
      entry: entry,
      reconnectConnectionId: reconnectConnectionId,
    ),
  );
}

class GoogleDriveConnectDialog extends StatefulWidget {
  const GoogleDriveConnectDialog({
    super.key,
    required this.flow,
    this.entry = GoogleDriveDialogEntry.connect,
    this.reconnectConnectionId,
  });

  final GoogleDriveConnectFlow flow;
  final GoogleDriveDialogEntry entry;
  final int? reconnectConnectionId;

  @override
  State<GoogleDriveConnectDialog> createState() => _GoogleDriveConnectDialogState();
}

class _GoogleDriveConnectDialogState extends State<GoogleDriveConnectDialog> {
  GoogleDriveConnectFlow get flow => widget.flow;
  int? _busyConnectionId;
  final _setupForm = GlobalKey<FormState>();
  final _clientId = TextEditingController();
  final _clientSecret = TextEditingController();
  bool _showSecret = false;

  /// Wizard steps the organizer has opened (1-3); step 4 is done when the details are valid.
  final Set<int> _stepsDone = {};

  static const _green = Color(0xFF16A34A);
  static const _red = Color(0xFFB91C1C);
  static const _body = TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textSecondary);

  @override
  void initState() {
    super.initState();
    _clientId.addListener(_onDetailsChanged);
    _clientSecret.addListener(_onDetailsChanged);
    _begin();
  }

  Future<void> _begin() async {
    await flow.start();
    if (!mounted || flow.phase == DriveFlowPhase.unavailable) return;
    switch (widget.entry) {
      case GoogleDriveDialogEntry.connect:
        break;
      case GoogleDriveDialogEntry.manage:
        if (flow.phase != DriveFlowPhase.error) flow.manage();
      case GoogleDriveDialogEntry.reconnect:
        final id = widget.reconnectConnectionId ?? flow.status?.assignment?.connectionId;
        if (flow.phase != DriveFlowPhase.error) await flow.showConnectNew(reconnect: id);
    }
  }

  @override
  void dispose() {
    _clientId.dispose();
    _clientSecret.dispose();
    flow.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop(flow.result);

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;
    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListenableBuilder(
          listenable: flow,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header scrolls with the content so small screens never overflow;
                // only the actions stay pinned.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(),
                        Padding(
                          padding: EdgeInsets.fromLTRB(isMobile ? 18 : 24, 4, isMobile ? 18 : 24, 8),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: KeyedSubtree(key: ValueKey(flow.phase), child: _content()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(isMobile ? 18 : 24, 8, isMobile ? 18 : 24, isMobile ? 16 : 20),
                  child: _actions(isMobile),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- header

  (String, String?) _titles() {
    switch (flow.phase) {
      case DriveFlowPhase.alreadyConnected:
        return ('Google Drive is already connected', 'Google Drive is already connected for this competition.');
      case DriveFlowPhase.chooseExisting:
        return flow.managing
            ? ('Manage Google Drive', 'Choose which of your organization\'s Google Drive accounts this competition uses.')
            : (
                'Google Drive Already Connected',
                'Your organization has already connected a Google Drive account. Would you like to use the '
                    'same Google Drive for this competition?'
              );
      case DriveFlowPhase.inProgress:
        return ('Connecting Google Drive', 'Please keep this window open.');
      case DriveFlowPhase.success:
        return ('Google Drive connected', null);
      case DriveFlowPhase.error:
        return ('Google Drive was not connected', null);
      case DriveFlowPhase.setupClient:
        return (
          'Set up Google sign-in',
          'One-time setup for your organization, about 3 minutes. Follow the steps; after this, '
              'connecting Google Drive is one click for every competition.'
        );
      case DriveFlowPhase.connectNew:
        final target = flow.reconnectTarget;
        if (target != null) {
          return ('Reconnect Google Drive', 'Sign in again as ${target.accountEmail} to renew this connection.');
        }
        return (
          'Connect Google Drive',
          'Securely connect your Google account to store and manage this competition\'s videos.'
        );
      case DriveFlowPhase.unavailable:
      case DriveFlowPhase.loading:
        return ('Connect Google Drive', null);
    }
  }

  Widget _header() {
    final (title, subtitle) = _titles();
    final closable = flow.phase != DriveFlowPhase.inProgress;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 10, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.all(10),
            child: const CustomPaint(painter: GoogleDriveGlyphPainter()),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.25)),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle, style: _body),
                ],
              ],
            ),
          ),
          if (closable)
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: _close,
            ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- body

  Widget _content() {
    switch (flow.phase) {
      case DriveFlowPhase.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        );
      case DriveFlowPhase.unavailable:
        return _notice(
          flow.status?.platformMessage ?? 'Google Drive connection is not available yet.',
          tone: _Tone.warning,
        );
      case DriveFlowPhase.alreadyConnected:
        return _alreadyConnected();
      case DriveFlowPhase.chooseExisting:
        return _chooser();
      case DriveFlowPhase.setupClient:
        return _setupClient();
      case DriveFlowPhase.connectNew:
        return _connectNew();
      case DriveFlowPhase.inProgress:
      case DriveFlowPhase.success:
      case DriveFlowPhase.error:
        return _progress();
    }
  }

  Widget _connectNew() {
    final folder = flow.status?.competitionFolderName;
    final root = flow.status?.rootFolderName ?? 'Yoga competition videos';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _explain(Icons.account_circle_outlined, 'Choose your Google account',
            'Google opens a secure window where you pick the account and grant permission.'),
        _explain(Icons.lock_outline_rounded, 'Only this app\'s files',
            'The app can only see and manage the folders and videos it creates. Your other files stay private.'),
        _explain(Icons.create_new_folder_outlined, 'Folder created automatically',
            folder != null
                ? 'Videos are stored in "$root / $folder".'
                : 'A folder for this competition is created in "$root" when you save it.'),
        if (flow.notice != null) ...[
          const SizedBox(height: 4),
          _notice(flow.notice!, tone: _Tone.warning),
        ],
      ],
    );
  }

  // Google Cloud Console pages for each setup step. Google has no API that creates
  // OAuth clients, so the wizard opens the exact page and the organizer clicks there.
  static const _enableDriveUrl = 'https://console.cloud.google.com/flows/enableapi?apiid=drive.googleapis.com';
  static const _consentUrl = 'https://console.cloud.google.com/auth/branding';
  static const _publishUrl = 'https://console.cloud.google.com/auth/audience';
  static const _createClientUrl = 'https://console.cloud.google.com/auth/clients/create';

  static final _clientIdPattern = RegExp(r'^[0-9A-Za-z._-]{10,200}\.apps\.googleusercontent\.com$');

  bool get _clientIdValid => _clientIdPattern.hasMatch(_clientId.text.trim());

  bool get _clientSecretValid {
    final value = _clientSecret.text.trim();
    return value.isNotEmpty && !RegExp(r'\s').hasMatch(value);
  }

  bool get _detailsComplete => _clientIdValid && _clientSecretValid;

  void _onDetailsChanged() {
    _autoFillFromJson(_clientId) || _autoFillFromJson(_clientSecret);
    if (mounted) setState(() {});
  }

  /// When the organizer pastes Google's downloaded client JSON into either field,
  /// split it into client ID and secret automatically.
  bool _autoFillFromJson(TextEditingController source) {
    final text = source.text.trim();
    if (!text.startsWith('{')) return false;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) return false;
      final inner = decoded['web'] ?? decoded['installed'] ?? decoded;
      if (inner is! Map) return false;
      final id = inner['client_id'];
      final secret = inner['client_secret'];
      if (id is! String || secret is! String) return false;
      _clientId.value = TextEditingValue(text: id.trim());
      _clientSecret.value = TextEditingValue(text: secret.trim());
      _stepsDone.addAll({1, 2, 3});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _openStep(int step, String url) async {
    setState(() => _stepsDone.add(step));
    await _open(url);
  }

  Widget _setupClient() {
    final base = Uri.base;
    final origin = (base.scheme == 'http' || base.scheme == 'https') && base.host.isNotEmpty ? base.origin : '';
    final host = base.host;
    final isLocal = host.isEmpty || host == 'localhost' || host == '127.0.0.1';
    InputDecoration deco(String label, String hint, {Widget? suffix, bool ok = false}) => InputDecoration(
          labelText: label,
          hintText: hint,
          suffixIcon: suffix ?? (ok ? const Icon(Icons.check_circle_rounded, color: _green, size: 20) : null),
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        );
    final idText = _clientId.text.trim();
    final secretText = _clientSecret.text.trim();
    return Form(
      key: _setupForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _wizardStep(
            number: 1,
            title: 'Enable Google Drive API',
            text: 'Opens your Google Cloud project with Drive API selected. Click "Enable" there.',
            action: _stepButton(1, 'Enable Drive API', Icons.power_settings_new_rounded, _enableDriveUrl,
                key: const ValueKey('wizard-enable-drive')),
          ),
          _wizardStep(
            number: 2,
            title: 'Set up the consent screen',
            text: 'Enter an app name and your email (skip the logo). Then click "Publish app" and confirm, so '
                'the status shows "In production". If you skip this, Google shows "Access blocked".',
            details: [
              if (!isLocal) _copyRow('Authorized domain', host),
            ],
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _stepButton(2, 'Open consent screen', Icons.badge_outlined, _consentUrl,
                    key: const ValueKey('wizard-consent')),
                OutlinedButton(
                  onPressed: () => _open(_publishUrl),
                  style: _smallOutlined(),
                  child: const Text('Publish app'),
                ),
              ],
            ),
          ),
          _wizardStep(
            number: 3,
            title: 'Create the OAuth client',
            text: 'Choose "Web application", add the origin below, click Create, then download the JSON '
                'or copy the client ID and secret.',
            details: [
              _copyRow('Application type', 'Web application'),
              if (origin.isNotEmpty) _copyRow('Authorized JavaScript origin', origin),
            ],
            action: _stepButton(3, 'Create client', Icons.key_rounded, _createClientUrl,
                key: const ValueKey('wizard-create-client')),
          ),
          _wizardStep(
            number: 4,
            title: 'Paste the details',
            text: 'Tip: paste the whole downloaded JSON into either field and both are filled in for you.',
            done: _detailsComplete,
            isLast: true,
            details: [
              const SizedBox(height: 4),
              TextFormField(
                key: const ValueKey('oauth-client-id'),
                controller: _clientId,
                decoration: deco('Client ID', 'xxxxxxxx.apps.googleusercontent.com', ok: _clientIdValid),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (v) => idText.isEmpty || _clientIdPattern.hasMatch((v ?? '').trim())
                    ? null
                    : 'Client ID ends with .apps.googleusercontent.com',
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('oauth-client-secret'),
                controller: _clientSecret,
                obscureText: !_showSecret,
                enableSuggestions: false,
                autocorrect: false,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: deco(
                  'Client secret',
                  'GOCSPX-…',
                  suffix: IconButton(
                    tooltip: _showSecret ? 'Hide' : 'Show',
                    icon: Icon(_showSecret ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _showSecret = !_showSecret),
                  ),
                ),
                validator: (_) => secretText.isNotEmpty && RegExp(r'\s').hasMatch(secretText)
                    ? 'The client secret cannot contain spaces'
                    : null,
              ),
              const SizedBox(height: 6),
              const Text('The secret is stored encrypted and is never shown again.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
          if (flow.notice != null) ...[
            const SizedBox(height: 10),
            _notice(flow.notice!, tone: _Tone.error),
          ],
        ],
      ),
    );
  }

  void _saveClient() {
    if (!_detailsComplete || !(_setupForm.currentState?.validate() ?? false)) return;
    flow.saveClient(_clientId.text, _clientSecret.text);
  }

  ButtonStyle _smallOutlined() => OutlinedButton.styleFrom(
        foregroundColor: AppTheme.primaryColor,
        side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.6)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );

  Widget _stepButton(int step, String label, IconData icon, String url, {Key? key}) {
    return FilledButton.icon(
      key: key,
      onPressed: () => _openStep(step, url),
      style: FilledButton.styleFrom(
        backgroundColor: _stepsDone.contains(step) ? _green : AppTheme.primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(_stepsDone.contains(step) ? Icons.check_rounded : icon, size: 16),
      label: Text(label),
    );
  }

  Widget _wizardStep({
    required int number,
    required String title,
    required String text,
    Widget? action,
    List<Widget> details = const [],
    bool? done,
    bool isLast = false,
  }) {
    final complete = done ?? _stepsDone.contains(number);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: complete ? _green : AppTheme.primaryColor.withValues(alpha: 0.10),
                ),
                child: complete
                    ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                    : Text('$number',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.primaryColor)),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: complete ? _green.withValues(alpha: 0.5) : AppColors.borderLight,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  ),
                  const SizedBox(height: 2),
                  Text(text, style: _body),
                  ...details,
                  if (action != null) ...[
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerLeft, child: action),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _copyRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 4, 2, 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                SelectableText(value,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.copy_rounded, size: 17),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.maybeOf(context)
                  ?.showSnackBar(SnackBar(content: Text('$label copied'), duration: const Duration(seconds: 1)));
            },
          ),
        ],
      ),
    );
  }

  Widget _explain(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(text, style: _body),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _alreadyConnected() {
    final status = flow.status!;
    final assignment = status.assignment;
    final email = assignment?.accountEmail ?? status.legacyAccountEmail ?? 'Google account';
    final folderName = assignment?.folderName;
    final folderUrl = assignment?.folderUrl ?? status.legacyFolderUrl;
    final verified = assignment?.lastVerifiedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoCard(children: [
          _infoRow(Icons.check_circle_rounded, _green, 'Connected account', email),
          if (folderName != null || folderUrl != null)
            _infoRow(Icons.folder_rounded, const Color(0xFFF59E0B), 'Competition folder',
                folderName ?? 'Competition folder',
                trailing: folderUrl == null
                    ? null
                    : TextButton(onPressed: () => _open(folderUrl), child: const Text('Open'))),
          if (verified != null)
            _infoRow(Icons.verified_outlined, AppColors.textMuted, 'Last verified', _formatDate(verified)),
        ]),
        if (assignment?.needsReconnect == true)
          _notice(assignment?.statusMessage ?? 'This Google account needs to be reconnected.', tone: _Tone.error),
        if (status.scenario == GoogleDriveScenario.legacy)
          status.legacyNeedsReconnect
              ? _notice('Google no longer accepts this connection. Reconnect so participants can upload videos again.',
                  tone: _Tone.error)
              : _notice('This competition uses the earlier Drive setup. Reconnect to move it to one-click Google Drive; '
                  'videos already uploaded keep working.', tone: _Tone.info),
      ],
    );
  }

  Widget _chooser() {
    final list = flow.connections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in list) _connectionTile(c),
        if (list.isEmpty) _notice('No Google Drive accounts are connected yet.', tone: _Tone.info),
      ],
    );
  }

  Widget _connectionTile(GoogleDriveConnectionInfo c) {
    final selected = flow.selectedConnectionId == c.id;
    final usable = c.isActive;
    final busy = _busyConnectionId == c.id;
    final subtitle = <String>[
      if (c.needsReconnect) 'Needs reconnect',
      if (c.competitionCount > 0) 'Used by ${c.competitionCount} competition${c.competitionCount == 1 ? '' : 's'}',
      if (c.lastVerifiedAt != null) 'Verified ${_formatDate(c.lastVerifiedAt!)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppTheme.primaryColor.withValues(alpha: 0.06) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppTheme.primaryColor : AppColors.borderLight, width: selected ? 1.6 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: usable ? () => flow.selectConnection(c.id) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    selected && usable ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                    color: usable ? AppTheme.primaryColor : AppColors.borderLight,
                    semanticLabel: selected ? 'Selected' : 'Not selected',
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.accountEmail,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: usable ? AppColors.textPrimary : AppColors.textMuted)),
                      if (c.assignedToThisCompetition)
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Text('Used by this competition',
                              style: TextStyle(fontSize: 12, color: _green, fontWeight: FontWeight.w600)),
                        ),
                      if (subtitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ),
                    ],
                  ),
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else if (flow.managing || c.needsReconnect)
                  PopupMenuButton<String>(
                    tooltip: 'Account actions',
                    onSelected: (action) => action == 'reconnect'
                        ? flow.showConnectNew(reconnect: c.id)
                        : _disconnectAccount(c),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'reconnect', child: Text('Reconnect account')),
                      if (!c.assignedToThisCompetition && c.competitionCount == 0)
                        const PopupMenuItem(value: 'disconnect', child: Text('Disconnect account')),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _disconnectAccount(GoogleDriveConnectionInfo c) async {
    final ok = await _confirm(
      'Disconnect ${c.accountEmail}?',
      'The app stops using this Google account and Google access is revoked. Files already in its Drive are not deleted.',
      'Disconnect',
    );
    if (!ok || !mounted) return;
    setState(() => _busyConnectionId = c.id);
    var outcome = await flow.disconnectAccount(c.id);
    if (!outcome.success && outcome.needsConfirmation && mounted) {
      setState(() => _busyConnectionId = null);
      final again = await _confirm('Uploaded videos are stored there', outcome.message ?? '', 'Disconnect anyway');
      if (!again || !mounted) return;
      setState(() => _busyConnectionId = c.id);
      outcome = await flow.disconnectAccount(c.id, confirm: true);
    }
    if (!mounted) return;
    setState(() => _busyConnectionId = null);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(outcome.success ? 'Google account disconnected.' : (outcome.message ?? 'Could not disconnect.')),
    ));
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }

  Widget _progress() {
    const labels = {
      DriveStep.connectAccount: 'Connecting Google Account',
      DriveStep.verifyDrive: 'Verifying Google Drive',
      DriveStep.createFolder: 'Creating Competition Folder',
      DriveStep.complete: 'Completing Connection',
    };
    final result = flow.result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _infoCard(children: [
          for (final step in DriveStep.values)
            _stepRow(labels[step]!, flow.steps[step]!, flow.stepDetails[step], isLast: step == DriveStep.complete),
        ]),
        if (flow.phase == DriveFlowPhase.error && flow.errorMessage != null)
          _notice(flow.errorMessage!, tone: _Tone.error),
        if (flow.phase == DriveFlowPhase.success && result != null)
          _notice(
            result.pendingUntilSave
                ? 'Google Drive ${result.connection.accountEmail} is ready. Save the competition to create its folder and finish connecting.'
                : 'Participant videos for this competition will be stored in "${result.assignment?.folderName ?? 'the competition folder'}".',
            tone: _Tone.success,
          ),
      ],
    );
  }

  Widget _stepRow(String label, DriveStepState state, String? detail, {required bool isLast}) {
    Widget icon;
    Color color;
    switch (state) {
      case DriveStepState.done:
        color = _green;
        icon = const Icon(Icons.check_circle_rounded, color: _green, size: 24);
      case DriveStepState.active:
        color = AppTheme.primaryColor;
        icon = SizedBox(
          width: 24,
          height: 24,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppTheme.primaryColor),
          ),
        );
      case DriveStepState.failed:
        color = _red;
        icon = const Icon(Icons.error_rounded, color: _red, size: 24);
      case DriveStepState.skipped:
        color = _green;
        icon = const Icon(Icons.check_circle_outline_rounded, color: _green, size: 24);
      case DriveStepState.deferred:
        color = const Color(0xFF92400E);
        icon = const Icon(Icons.schedule_rounded, color: Color(0xFFD97706), size: 24);
      case DriveStepState.pending:
        color = AppColors.textMuted;
        icon = const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.borderLight, size: 24);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: state == DriveStepState.pending ? AppColors.textMuted : AppColors.textPrimary)),
                if (detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(detail, style: TextStyle(fontSize: 12.5, color: color)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- actions

  Widget _actions(bool isMobile) {
    final primary = FilledButton.styleFrom(
      backgroundColor: AppTheme.primaryColor,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final secondary = OutlinedButton.styleFrom(
      foregroundColor: AppTheme.primaryColor,
      side: BorderSide(color: AppTheme.primaryColor),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final cancel = TextButton(onPressed: _close, child: const Text('Cancel'));
    final buttons = <Widget>[];
    switch (flow.phase) {
      case DriveFlowPhase.loading:
        buttons.add(cancel);
      case DriveFlowPhase.unavailable:
        buttons.add(FilledButton(onPressed: _close, style: primary, child: const Text('Close')));
      case DriveFlowPhase.alreadyConnected:
        final assignmentId = flow.status?.assignment?.connectionId;
        buttons.addAll([
          TextButton(onPressed: _close, child: const Text('Close')),
          OutlinedButton.icon(
            onPressed: flow.manage,
            style: secondary,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Manage Connection'),
          ),
          FilledButton.icon(
            onPressed: () => flow.showConnectNew(reconnect: assignmentId),
            style: primary,
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text('Reconnect'),
          ),
        ]);
      case DriveFlowPhase.setupClient:
        buttons.addAll([
          cancel,
          FilledButton.icon(
            key: const ValueKey('save-oauth-client'),
            onPressed: flow.savingClient || !_detailsComplete ? null : _saveClient,
            style: primary,
            icon: flow.savingClient
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.link_rounded, size: 18),
            label: const Text('Connect Google Drive'),
          ),
        ]);
      case DriveFlowPhase.chooseExisting:
        buttons.addAll([
          cancel,
          if (flow.managing)
            TextButton(onPressed: flow.showSetupClient, child: const Text('Change Google sign-in')),
          OutlinedButton.icon(
            onPressed: () => flow.showConnectNew(),
            style: secondary,
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
            label: const Text('Connect Another Google Drive'),
          ),
          FilledButton.icon(
            onPressed: flow.selectedConnectionId == null ? null : flow.useSelected,
            style: primary,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Use Existing Google Drive'),
          ),
        ]);
      case DriveFlowPhase.connectNew:
        final canGoBack = flow.connections.any((c) => c.isActive) && flow.reconnectTarget == null;
        buttons.addAll([
          cancel,
          if (canGoBack)
            TextButton(onPressed: flow.manage, child: const Text('Use a connected account')),
          // Without a connected account there is no "Manage" screen, so a wrong or
          // blocked OAuth client must be replaceable from here.
          if (!flow.awaitingGoogle)
            TextButton(onPressed: flow.showSetupClient, child: const Text('Change Google sign-in')),
          _GoogleButton(
            busy: flow.preparingPopup || flow.awaitingGoogle,
            enabled: flow.googleSupported && !flow.preparingPopup,
            // Opens Google's popup synchronously within this click.
            onPressed: flow.continueWithGoogle,
          ),
        ]);
      case DriveFlowPhase.inProgress:
        buttons.add(FilledButton(onPressed: null, style: primary, child: const Text('Connecting…')));
      case DriveFlowPhase.success:
        buttons.add(FilledButton.icon(
          onPressed: _close,
          style: primary,
          icon: const Icon(Icons.done_rounded, size: 18),
          label: const Text('Done'),
        ));
      case DriveFlowPhase.error:
        final reauth = flow.errorCode == 'REAUTH_REQUIRED';
        buttons.addAll([
          TextButton(onPressed: _close, child: const Text('Close')),
          FilledButton.icon(
            onPressed: flow.retry,
            style: primary,
            icon: Icon(reauth ? Icons.sync_rounded : Icons.refresh_rounded, size: 18),
            label: Text(reauth ? 'Reconnect' : 'Try again'),
          ),
        ]);
    }
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: buttons,
    );
  }

  // ----------------------------------------------------------------- pieces

  Widget _infoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _infoRow(IconData icon, Color color, String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _notice(String text, {required _Tone tone}) {
    final (bg, fg, icon) = switch (tone) {
      _Tone.error => (const Color(0xFFFEE2E2), const Color(0xFF991B1B), Icons.error_outline_rounded),
      _Tone.warning => (const Color(0xFFFEF3C7), const Color(0xFF92400E), Icons.info_outline_rounded),
      _Tone.success => (const Color(0xFFDCFCE7), const Color(0xFF166534), Icons.check_circle_outline_rounded),
      _Tone.info => (const Color(0xFFE0F2FE), const Color(0xFF075985), Icons.info_outline_rounded),
    };
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.4, color: fg))),
        ],
      ),
    );
  }

  static String _formatDate(DateTime value) => DateFormat('d MMM yyyy, h:mm a').format(value.toLocal());
}

enum _Tone { error, warning, success, info }

/// "Continue with Google" in Google's sign-in button style.
class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, required this.busy, required this.enabled});

  final VoidCallback onPressed;
  final bool busy;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const ValueKey('continue-with-google'),
      onPressed: enabled && !busy ? onPressed : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F1F1F),
        side: const BorderSide(color: Color(0xFF747775)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          else
            const SizedBox(width: 18, height: 18, child: CustomPaint(painter: _GoogleGPainter())),
          const SizedBox(width: 10),
          const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Simple three-colour Google Drive mark.
class GoogleDriveGlyphPainter extends CustomPainter {
  const GoogleDriveGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final green = Paint()..color = const Color(0xFF0F9D58);
    final yellow = Paint()..color = const Color(0xFFF4B400);
    final blue = Paint()..color = const Color(0xFF4285F4);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.33, h * 0.05)
          ..lineTo(w * 0.67, h * 0.05)
          ..lineTo(w * 1.0, h * 0.63)
          ..lineTo(w * 0.67, h * 0.63)
          ..close(),
        yellow);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.33, h * 0.05)
          ..lineTo(w * 0.50, h * 0.34)
          ..lineTo(w * 0.17, h * 0.92)
          ..lineTo(0, h * 0.63)
          ..close(),
        green);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.17, h * 0.92)
          ..lineTo(w * 0.33, h * 0.63)
          ..lineTo(w * 1.0, h * 0.63)
          ..lineTo(w * 0.83, h * 0.92)
          ..close(),
        blue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, -0.75, -1.6, false, arc(const Color(0xFFEA4335)));
    canvas.drawArc(rect, -2.35, -1.55, false, arc(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 2.3, -1.5, false, arc(const Color(0xFF34A853)));
    canvas.drawArc(rect, 0.8, -0.8, false, arc(const Color(0xFF4285F4)));
    canvas.drawLine(Offset(size.width / 2, size.height / 2), Offset(size.width - stroke / 2, size.height / 2),
        arc(const Color(0xFF4285F4)));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
