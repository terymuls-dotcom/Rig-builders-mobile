import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'src/gemini_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RigBuildersApp());
}

class RigBuildersApp extends StatelessWidget {
  const RigBuildersApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Rig Builders',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF8B5CF6),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF09090D),
          useMaterial3: true,
        ),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const storage = FlutterSecureStorage();
  final keyInput = TextEditingController();
  final promptInput = TextEditingController();
  final gemini = GeminiService();
  String? apiKey;
  String output = 'Your Roblox rig-building assistant is ready.';
  bool busy = false;
  bool revealKey = false;

  @override
  void initState() {
    super.initState();
    storage.read(key: 'gemini_api_key').then((value) {
      if (mounted) setState(() => apiKey = value);
    });
  }

  @override
  void dispose() {
    keyInput.dispose();
    promptInput.dispose();
    super.dispose();
  }

  Future<void> saveKey() async {
    final value = keyInput.text.trim();
    if (value.isEmpty) return;
    await storage.write(key: 'gemini_api_key', value: value);
    if (!mounted) return;
    setState(() {
      apiKey = value;
      keyInput.clear();
    });
    Navigator.pop(context);
  }

  Future<void> settings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('GEMINI API SETTINGS',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          TextField(
            controller: keyInput,
            obscureText: !revealKey,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: 'Paste Gemini API key',
              suffixIcon: IconButton(
                onPressed: () => setState(() => revealKey = !revealKey),
                icon: Icon(revealKey ? Icons.visibility_off : Icons.visibility),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: saveKey,
              child: const Text('SAVE KEY SECURELY'),
            ),
          ),
          if (apiKey != null)
            TextButton(
              onPressed: () async {
                await storage.delete(key: 'gemini_api_key');
                if (!mounted) return;
                setState(() => apiKey = null);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
              child: const Text('REMOVE SAVED KEY'),
            ),
          const SizedBox(height: 8),
          const Text(
            'Stored in device secure storage. A key used directly by a mobile app can still be extracted from a compromised device.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ]),
      ),
    );
  }

  Future<void> askGemini() async {
    final prompt = promptInput.text.trim();
    if (prompt.isEmpty || busy) return;
    if (apiKey == null || apiKey!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add your Gemini API key in Settings.')),
      );
      return;
    }
    setState(() {
      busy = true;
      output = 'Gemini is thinking…';
    });
    try {
      final result = await gemini.generate(
        apiKey: apiKey!,
        prompt: 'You are Rig Builders, a Roblox rig-building assistant. '
            'Give practical, accurate Roblox Studio guidance. Do not claim '
            'to modify a project unless a connected tool confirms it.\n\n'
            'User request: $prompt',
      );
      if (mounted) setState(() => output = result);
    } catch (error) {
      if (mounted) setState(() => output = 'Request failed: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('RIG BUILDERS'),
          actions: [
            IconButton(
              onPressed: settings,
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF191425),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF49366B)),
                ),
                child: Row(children: [
                  Icon(
                    apiKey == null ? Icons.key : Icons.check_circle,
                    color: const Color(0xFFC4B5FD),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(apiKey == null
                        ? 'Gemini not configured'
                        : 'Gemini API key saved on this device'),
                  ),
                  TextButton(onPressed: settings, child: const Text('SET UP')),
                ]),
              ),
              const SizedBox(height: 22),
              const Text('AI RIG ASSISTANT',
                  style: TextStyle(
                      color: Color(0xFFC4B5FD),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.3)),
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(minHeight: 190),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF14141C),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF292936)),
                ),
                child: SelectableText(output),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: promptInput,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Describe the Roblox rig you want to build…',
                  filled: true,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy ? null : askGemini,
                icon: busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(busy ? 'WORKING…' : 'ASK GEMINI'),
              ),
              const SizedBox(height: 24),
              const Text('MODULES',
                  style: TextStyle(
                      color: Color(0xFFC4B5FD),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.3)),
              const SizedBox(height: 10),
              const _Module(
                  icon: Icons.accessibility_new,
                  title: 'R6 / R15 Rig Builder',
                  subtitle: 'Rig creation workflows',
                  status: 'PLANNED'),
              const _Module(
                  icon: Icons.animation,
                  title: 'Animation Setup',
                  subtitle: 'Animation and attachment workflows',
                  status: 'PLANNED'),
              const _Module(
                  icon: Icons.hub_outlined,
                  title: 'MCP Connections',
                  subtitle: 'External tools and Studio bridge',
                  status: 'NEXT'),
            ],
          ),
        ),
      );
}

class _Module extends StatelessWidget {
  const _Module(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.status});
  final IconData icon;
  final String title;
  final String subtitle;
  final String status;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF14141C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF292936)),
        ),
        child: Row(children: [
          Icon(icon, color: const Color(0xFFC4B5FD), size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
          ),
          Text(status,
              style: const TextStyle(
                  color: Color(0xFFC4B5FD),
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),
        ]),
      );
}
