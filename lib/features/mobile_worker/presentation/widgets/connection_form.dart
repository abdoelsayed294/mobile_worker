import 'package:flutter/material.dart';
import '../../../../core/helpers/app_constants.dart';
import '../../domain/entities/worker_config.dart';

class ConnectionForm extends StatefulWidget {
  const ConnectionForm({super.key, required this.onConnect, required this.enabled});
  final ValueChanged<WorkerConfig> onConnect;
  final bool enabled;

  @override
  State<ConnectionForm> createState() => _ConnectionFormState();
}

class _ConnectionFormState extends State<ConnectionForm> {
  final _formKey = GlobalKey<FormState>();
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '${AppConstants.defaultCoordinatorPort}');
  final _idController = TextEditingController(text: 'MOBILE-01');
  final _charsetController = TextEditingController(text: AppConstants.defaultCharset);
  final _lengthController = TextEditingController(text: '5');
  final _hashController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    _idController.dispose();
    _charsetController.dispose();
    _lengthController.dispose();
    _hashController.dispose();
    super.dispose();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required field' : null;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field('Coordinator IP', _ipController, hint: 'e.g. 192.168.1.50', validator: _required),
          Row(children: [
            Expanded(child: _field('Port', _portController, keyboard: TextInputType.number, validator: _required)),
            const SizedBox(width: 12),
            Expanded(child: _field('Worker ID', _idController, validator: _required)),
          ]),
          _field('Character set', _charsetController, validator: _required),
          _field('Password length', _lengthController, keyboard: TextInputType.number, validator: _required),
          _field('Target SHA-256', _hashController, hint: '64 hexadecimal characters', validator: (v) {
            if (v == null || !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(v.trim())) return 'Enter a valid 64-character SHA-256 hash';
            return null;
          }),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: widget.enabled ? () {
                if (!_formKey.currentState!.validate()) return;
                final length = int.tryParse(_lengthController.text.trim());
                final port = int.tryParse(_portController.text.trim());
                if (length == null || length < 1 || port == null || port < 1 || port > 65535) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check port and password length')));
                  return;
                }
                widget.onConnect(WorkerConfig(
                  host: _ipController.text.trim(),
                  port: port,
                  workerId: _idController.text.trim(),
                  charset: _charsetController.text,
                  passwordLength: length,
                  targetHash: _hashController.text.trim().toLowerCase(),
                ));
              } : null,
              icon: const Icon(Icons.wifi),
              label: const Text('Connect as Mobile Worker'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {String? hint, TextInputType? keyboard, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          validator: validator,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          ),
        ),
      ]),
    );
  }
}
