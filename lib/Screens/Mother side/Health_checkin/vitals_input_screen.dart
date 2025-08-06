import 'package:flutter/material.dart';

class VitalsInputScreen extends StatefulWidget {
  @override
  _VitalsInputScreenState createState() => _VitalsInputScreenState();
}

class _VitalsInputScreenState extends State<VitalsInputScreen> {
  final _formKey = GlobalKey<FormState>();
  int? systolic, diastolic;
  double? temperature;
  int? heartRate, respiratoryRate;
  bool isCelsius = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Record Vitals'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Blood Pressure
              _buildVitalInput(
                title: 'Blood Pressure',
                fields: [
                  _buildNumberField(
                    label: 'Systolic',
                    hint: '120',
                    onSaved: (value) => systolic = int.tryParse(value ?? ''),
                    validator: _validateBP,
                    suffix: 'mmHg',
                  ),
                  _buildNumberField(
                    label: 'Diastolic',
                    hint: '80',
                    onSaved: (value) => diastolic = int.tryParse(value ?? ''),
                    validator: _validateBP,
                    suffix: 'mmHg',
                  ),
                ],
                warning: (systolic != null && diastolic != null && systolic! > 140 && diastolic! > 90)
                    ? 'High blood pressure detected'
                    : null,
              ),

              Divider(height: 32),

              // Temperature
              _buildVitalInput(
                title: 'Temperature',
                fields: [
                  _buildNumberField(
                    label: 'Value',
                    hint: '36.5',
                    onSaved: (value) => temperature = double.tryParse(value ?? ''),
                    validator: _validateTemp,
                    suffix: isCelsius ? '°C' : '°F',
                  ),
                ],
                trailing: ToggleButtons(
                  isSelected: [isCelsius, !isCelsius],
                  onPressed: (index) {
                    setState(() {
                      isCelsius = index == 0;
                      if (temperature != null) {
                        temperature = isCelsius
                            ? (temperature! - 32) * 5/9
                            : temperature! * 9/5 + 32;
                      }
                    });
                  },
                  children: [Text('°C'), Text('°F')],
                ),
                warning: (temperature != null && ((isCelsius && temperature! > 37.5) || (!isCelsius && temperature! > 99.5)))
                    ? 'Fever detected'
                    : null,
              ),

              // Heart Rate
              _buildVitalInput(
                title: 'Heart Rate',
                fields: [
                  _buildNumberField(
                    label: 'Value',
                    hint: '72',
                    onSaved: (value) => heartRate = int.tryParse(value ?? ''),
                    validator: _validateHR,
                    suffix: 'bpm',
                  ),
                ],
                info: 'Normal range: 60-100 bpm',
              ),

              // Respiratory Rate
              _buildVitalInput(
                title: 'Respiratory Rate',
                fields: [
                  _buildNumberField(
                    label: 'Value',
                    hint: '16',
                    onSaved: (value) => respiratoryRate = int.tryParse(value ?? ''),
                    validator: _validateRR,
                    suffix: 'rpm',
                  ),
                ],
                info: 'Normal range: 12-20 rpm',
              ),

              SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Back'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                      foregroundColor: Colors.black,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _saveVitals,
                    child: Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVitalInput({
    required String title,
    required List<Widget> fields,
    Widget? trailing,
    String? warning,
    String? info,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (trailing != null) ...[
              Spacer(),
              trailing,
            ],
          ],
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: fields,
        ),
        if (warning != null)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber_outlined, color: Colors.orange, size: 16),
                SizedBox(width: 4),
                Text(
                  warning,
                  style: TextStyle(color: Colors.orange),
                ),
              ],
            ),
          ),
        if (info != null)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue, size: 16),
                SizedBox(width: 4),
                Text(
                  info,
                  style: TextStyle(color: Colors.blue),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildNumberField({
    required String label,
    required String hint,
    required FormFieldSetter<String> onSaved,
    required FormFieldValidator<String> validator,
    String? suffix,
  }) {
    return SizedBox(
      width: 120,
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixText: suffix,
          border: OutlineInputBorder(),
        ),
        keyboardType: TextInputType.number,
        onSaved: onSaved,
        validator: validator,
      ),
    );
  }

  String? _validateBP(String? value) {
    if (value == null || value.isEmpty) return null;
    final num = int.tryParse(value);
    if (num == null) return 'Invalid number';
    if (num < 30 || num > 250) return 'Unrealistic value';
    return null;
  }

  String? _validateTemp(String? value) {
    if (value == null || value.isEmpty) return null;
    final num = double.tryParse(value);
    if (num == null) return 'Invalid number';
    if (isCelsius && (num < 30 || num > 45)) return 'Unrealistic';
    if (!isCelsius && (num < 86 || num > 113)) return 'Unrealistic';
    return null;
  }

  String? _validateHR(String? value) {
    if (value == null || value.isEmpty) return null;
    final num = int.tryParse(value);
    if (num == null) return 'Invalid number';
    if (num < 30 || num > 200) return 'Unrealistic value';
    return null;
  }

  String? _validateRR(String? value) {
    if (value == null || value.isEmpty) return null;
    final num = int.tryParse(value);
    if (num == null) return 'Invalid number';
    if (num < 6 || num > 40) return 'Unrealistic value';
    return null;
  }

  void _saveVitals() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      // TODO: Save vitals to database
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Vitals saved successfully')),
      );
      Navigator.pop(context);
    }
  }
}