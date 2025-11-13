import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Formulario Accesible',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: AccessibleFormScreen(),
    );
  }
}

class AccessibleFormScreen extends StatefulWidget {
  @override
  _AccessibleFormScreenState createState() => _AccessibleFormScreenState();
}

class _AccessibleFormScreenState extends State<AccessibleFormScreen> {
  final FlutterTts flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final _formKey = GlobalKey<FormState>();

  bool _isListening = false;

  TextEditingController _nombreController = TextEditingController();
  TextEditingController _emailController = TextEditingController();
  TextEditingController _telefonoController = TextEditingController();
  TextEditingController _mensajeController = TextEditingController();

  String _selectedOption = 'Opción 1';
  bool _aceptoTerminos = false;

  String _selectedCountry = 'Colombia';
  String _selectedCode = '+57';

  final Map<String, String> _countryCodes = {
    'Colombia': '+57',
    'México': '+52',
    'Argentina': '+54',
    'Perú': '+51',
    'Chile': '+56',
    'España': '+34',
  };

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage("es-ES");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) await flutterTts.speak(text);
  }

  Future<void> _startListening(TextEditingController controller,
      {bool isEmail = false}) async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      await _speech.listen(
        localeId: 'es_ES',
        onResult: (result) {
          String recognized = result.recognizedWords.toLowerCase();

          if (isEmail) {
            recognized = recognized
                .replaceAll(RegExp(r'\barroba\b'), '@')
                .replaceAll(RegExp(r'\barrova\b'), '@')
                .replaceAll(RegExp(r'\bpunto\b'), '.')
                .replaceAll(RegExp(r'\sespacio\b'), '')
                .replaceAll(RegExp(r'\s+'), '');
          }

          setState(() => controller.text = recognized);
        },
      );
    } else {
      _speak("El reconocimiento de voz no está disponible");
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
  }

  /// 🔹 Dictado del país
  Future<void> _listenForCountry() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      await _speech.listen(
        localeId: 'es_ES',
        onResult: (result) {
          String countrySpoken = result.recognizedWords.trim();
          if (countrySpoken.isNotEmpty) {
            for (var country in _countryCodes.keys) {
              if (country.toLowerCase() == countrySpoken.toLowerCase()) {
                setState(() {
                  _selectedCountry = country;
                  _selectedCode = _countryCodes[country]!;
                });
                _speak("Seleccionó $country. Indicativo $_selectedCode");
                break;
              }
            }
          }
        },
      );
    } else {
      _speak("El reconocimiento de voz no está disponible");
    }
  }

  _submitForm() {
    if (_formKey.currentState!.validate()) {
      if (!_aceptoTerminos) {
        _speak("Debe aceptar los términos y condiciones");
        return;
      }
      _speak("Formulario enviado correctamente. Gracias por registrarse");
    } else {
      _speak("Por favor, corrija los errores en el formulario");
    }
  }

  Widget _buildTextFieldWithSpeech({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String fieldName,
    required String description,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool isEmail = false,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              onPressed: () => _speak("Campo $fieldName. $description"),
            ),
            IconButton(
              icon: Icon(Icons.mic, color: Colors.red),
              tooltip: 'Hablar',
              onPressed: () {
                if (_isListening) {
                  _stopListening();
                } else {
                  _startListening(controller, isEmail: isEmail);
                }
              },
            ),
          ],
        ),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.all(12),
          ),
          onTap: () => _speak("Campo $fieldName. $description"),
        ),
      ],
    );
  }

  /// 🔹 Selector de país con micrófono
  Widget _buildCountrySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child:
                  Text("País *", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              onPressed: () => _speak(
                  "Seleccione o dicte su país. Esto actualizará el indicativo del teléfono."),
            ),
            IconButton(
              icon: Icon(Icons.mic, color: Colors.red),
              tooltip: 'Dictar país',
              onPressed: () {
                if (_isListening) {
                  _stopListening();
                } else {
                  _listenForCountry();
                }
              },
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          value: _countryCodes.keys.contains(_selectedCountry)
              ? _selectedCountry
              : null,
          items: _countryCodes.keys.map((String country) {
            return DropdownMenuItem<String>(
              value: country,
              child: Text(country),
            );
          }).toList(),
          onChanged: (newCountry) {
            setState(() {
              _selectedCountry = newCountry!;
              _selectedCode = _countryCodes[newCountry]!;
            });
            _speak("Seleccionó $newCountry. Indicativo $_selectedCode");
          },
          decoration: InputDecoration(border: OutlineInputBorder()),
        ),
      ],
    );
  }

  /// 🔹 Campo de teléfono con indicativo fijo
  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Teléfono *',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              onPressed: () => _speak(
                  "Ingrese su número de teléfono después del indicativo del país."),
            ),
            IconButton(
              icon: Icon(Icons.mic, color: Colors.red),
              tooltip: 'Dictar número',
              onPressed: () {
                if (_isListening) {
                  _stopListening();
                } else {
                  _startListening(_telefonoController);
                }
              },
            ),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                color: Colors.blue[50],
                child: Text(
                  _selectedCode,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _telefonoController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: '300 123 4567',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                  ),
                  onTap: () =>
                      _speak("Campo teléfono. Dicte o escriba su número."),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 🔹 Tipo de consulta con micrófono para dictar opción
  Widget _buildDropdownWithSpeech() {
    final opciones = ['Opción 1', 'Opción 2', 'Opción 3'];

    Future<void> _listenForOption() async {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        await _speech.listen(
          localeId: 'es_ES',
          onResult: (result) {
            String spoken = result.recognizedWords.trim().toLowerCase();
            if (spoken.isNotEmpty) {
              for (var opcion in opciones) {
                if (opcion.toLowerCase() == spoken) {
                  setState(() => _selectedOption = opcion);
                  _speak("Seleccionó $opcion");
                  break;
                }
              }
            }
          },
        );
      } else {
        _speak("El reconocimiento de voz no está disponible");
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Tipo de consulta *',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: Icon(Icons.help_outline, size: 18),
              onPressed: () => _speak(
                  "Seleccione o dicte el tipo de consulta. Puede decir Opción 1, Opción 2 o Opción 3."),
            ),
            IconButton(
              icon: Icon(Icons.mic, color: Colors.red),
              tooltip: 'Dictar tipo de consulta',
              onPressed: () {
                if (_isListening) {
                  _stopListening();
                } else {
                  _listenForOption();
                }
              },
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          value: opciones.contains(_selectedOption) ? _selectedOption : null,
          items: opciones
              .map((String value) =>
                  DropdownMenuItem(value: value, child: Text(value)))
              .toList(),
          onChanged: (newValue) {
            setState(() => _selectedOption = newValue!);
            _speak("Seleccionó $_selectedOption");
          },
          decoration: InputDecoration(border: OutlineInputBorder()),
        ),
      ],
    );
  }

  Widget _buildCheckboxWithSpeech() {
    return Row(
      children: [
        Checkbox(
          value: _aceptoTerminos,
          onChanged: (bool? value) {
            setState(() {
              _aceptoTerminos = value ?? false;
            });
            _speak(_aceptoTerminos
                ? "Términos aceptados"
                : "Términos no aceptados");
          },
        ),
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() => _aceptoTerminos = !_aceptoTerminos);
              _speak(_aceptoTerminos
                  ? "Términos aceptados"
                  : "Términos no aceptados");
            },
            child: Text('Acepto los términos y condiciones *',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  void _readFormSummary() {
    String summary = """
      Resumen del formulario:
      Nombre: ${_nombreController.text.isEmpty ? 'No ingresado' : _nombreController.text}.
      Email: ${_emailController.text.isEmpty ? 'No ingresado' : _emailController.text}.
      Teléfono: $_selectedCode ${_telefonoController.text.isEmpty ? 'No ingresado' : _telefonoController.text}.
      País: $_selectedCountry ($_selectedCode).
      Tipo de consulta: $_selectedOption.
      Mensaje: ${_mensajeController.text.isEmpty ? 'No ingresado' : _mensajeController.text}.
      Términos: ${_aceptoTerminos ? 'Aceptados' : 'No aceptados'}.
    """;
    _speak(summary);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FORMULARIO ACCESIBLE'),
        actions: [
          IconButton(
            icon: Icon(Icons.volume_up),
            onPressed: () => _speak(
                "Formulario de registro. Complete los campos obligatorios marcados con asterisco."),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Complete el formulario:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 20),
              _buildTextFieldWithSpeech(
                controller: _nombreController,
                label: 'Nombre completo *',
                hint: 'Ingrese su nombre completo',
                fieldName: 'Nombre completo',
                description: 'Requerido. Escriba su nombre y apellido',
                validator: (v) =>
                    v == null || v.isEmpty ? 'Por favor ingrese su nombre' : null,
              ),
              SizedBox(height: 15),
              _buildTextFieldWithSpeech(
                controller: _emailController,
                label: 'Correo electrónico *',
                hint: 'ejemplo@correo.com',
                fieldName: 'Correo electrónico',
                description: 'Requerido. Ingrese un email válido',
                isEmail: true,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v == null || !v.contains('@')
                    ? 'Ingrese un email válido'
                    : null,
              ),
              SizedBox(height: 15),
              _buildCountrySelector(),
              SizedBox(height: 15),
              _buildPhoneField(),
              SizedBox(height: 15),
              _buildDropdownWithSpeech(),
              SizedBox(height: 15),
              _buildTextFieldWithSpeech(
                controller: _mensajeController,
                label: 'Mensaje o comentarios',
                hint: 'Escriba su mensaje aquí...',
                fieldName: 'Mensaje',
                description: 'Opcional. Comentarios adicionales',
                maxLines: 3,
              ),
              SizedBox(height: 20),
              _buildCheckboxWithSpeech(),
              SizedBox(height: 25),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _submitForm,
                      icon: Icon(Icons.send),
                      label: Text('ENVIAR FORMULARIO'),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  IconButton(
                    icon: Icon(Icons.volume_up, color: Colors.blue),
                    onPressed: () =>
                        _speak("Botón para enviar la información del formulario."),
                  ),
                ],
              ),
              SizedBox(height: 20),
              Center(
                child: OutlinedButton.icon(
                  onPressed: _readFormSummary,
                  icon: Icon(Icons.audio_file),
                  label: Text('LEER RESUMEN DEL FORMULARIO'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _mensajeController.dispose();
    _speech.stop();
    flutterTts.stop();
    super.dispose();
  }
}
