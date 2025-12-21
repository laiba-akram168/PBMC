import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

final darkText = TextStyle(color: PBMCTheme.motherTextPrimary);

class VitalsInputScreen extends StatefulWidget {
  const VitalsInputScreen({super.key, required this.onSave});

  /// Callback to parent (DailyHealthDashboard).
  /// Passes: bpSys, bpDia, tempC, heartRate, respRate
  final Future<void> Function(
    int? bpSys,
    int? bpDia,
    double? tempC,
    int? heartRate,
    int? respRate,
  )
  onSave;

  @override
  State<VitalsInputScreen> createState() => _VitalsInputScreenState();
}

class _VitalsInputScreenState extends State<VitalsInputScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _systolic, _diastolic;
  double? _temperature; // in current unit mode
  int? _heartRate, _respiratoryRate;
  bool _isCelsius = true;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final textColor = TextStyle(color: PBMCTheme.motherTextPrimary);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: PBMCTheme.motherPrimary.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.monitor_heart,
                size: 20,
                color: PBMCTheme.motherPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Text('Record Vitals', style: textColor),
          ],
        ),
        backgroundColor: PBMCTheme.motherCardLight,
        iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherCardGradient,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Mother Side Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: PBMCTheme.motherSideGradient,
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AbsorbPointer(
              absorbing: _saving,
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildVitalCard(
                      title: 'Blood Pressure',
                      icon: Icons.monitor_heart_outlined,
                      fields: [
                        _buildNumberField(
                          width: 140,
                          label: 'Systolic',
                          hint: '120',
                          onSaved: (v) => _systolic = int.tryParse(v ?? ''),
                          validator: _validateBP,
                          suffix: 'mmHg',
                        ),
                        _buildNumberField(
                          width: 140,
                          label: 'Diastolic',
                          hint: '80',
                          onSaved: (v) => _diastolic = int.tryParse(v ?? ''),
                          validator: _validateBP,
                          suffix: 'mmHg',
                        ),
                      ],
                      warning:
                          (_systolic != null &&
                              _diastolic != null &&
                              _systolic! > 140 &&
                              _diastolic! > 90)
                          ? 'High blood pressure detected'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _buildVitalCard(
                      title: 'Temperature',
                      icon: Icons.thermostat_outlined,
                      fields: [
                        _buildNumberField(
                          width: 160,
                          label: 'Value',
                          hint: _isCelsius ? '36.5' : '98.6',
                          onSaved: (v) =>
                              _temperature = double.tryParse(v ?? ''),
                          validator: _validateTemp,
                          suffix: _isCelsius ? '°C' : '°F',
                        ),
                      ],
                      trailing: ToggleButtons(
                        isSelected: [_isCelsius, !_isCelsius],
                        onPressed: (index) {
                          setState(() {
                            if (_temperature != null) {
                              _temperature = (index == 0)
                                  ? (_isCelsius
                                        ? _temperature!
                                        : (_temperature! - 32) * 5 / 9)
                                  : (_isCelsius
                                        ? _temperature! * 9 / 5 + 32
                                        : _temperature!);
                            }
                            _isCelsius = index == 0;
                          });
                        },
                        children: const [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '°C',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '°F',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                        borderColor: Colors.white.withOpacity(0.3),
                        selectedBorderColor: Colors.white,
                        fillColor: Colors.white.withOpacity(0.1),
                        color: Colors.white,
                        selectedColor: PBMCTheme.primaryColor,
                      ),
                      warning:
                          (_temperature != null &&
                              ((_isCelsius && _temperature! > 37.5) ||
                                  (!_isCelsius && _temperature! > 99.5)))
                          ? 'Fever detected'
                          : null,
                      info: _isCelsius
                          ? 'Normal range: 36.5–37.5°C'
                          : 'Normal range: 97.7–99.5°F',
                    ),
                    const SizedBox(height: 16),
                    _buildVitalCard(
                      title: 'Heart Rate',
                      icon: Icons.favorite_outline,
                      fields: [
                        _buildNumberField(
                          width: 160,
                          label: 'Value',
                          hint: '72',
                          onSaved: (v) => _heartRate = int.tryParse(v ?? ''),
                          validator: _validateHR,
                          suffix: 'bpm',
                        ),
                      ],
                      warning:
                          (_heartRate != null &&
                              (_heartRate! < 60 || _heartRate! > 100))
                          ? 'Abnormal heart rate'
                          : null,
                      info: 'Normal range: 60–100 bpm',
                    ),
                    const SizedBox(height: 16),
                    _buildVitalCard(
                      title: 'Respiratory Rate',
                      icon: Icons.air_outlined,
                      fields: [
                        _buildNumberField(
                          width: 160,
                          label: 'Value',
                          hint: '16',
                          onSaved: (v) =>
                              _respiratoryRate = int.tryParse(v ?? ''),
                          validator: _validateRR,
                          suffix: 'rpm',
                        ),
                      ],
                      warning:
                          (_respiratoryRate != null &&
                              (_respiratoryRate! < 12 ||
                                  _respiratoryRate! > 20))
                          ? 'Abnormal respiratory rate'
                          : null,
                      info: 'Normal range: 12–20 rpm',
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(color: PBMCTheme.primaryColor),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _saving ? null : _saveVitals,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PBMCTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            elevation: 2,
                          ),
                          child: _saving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Save Vitals',
                                  style: darkText.copyWith(color: Colors.white),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- UI helpers ----------
  Widget _buildVitalCard({
    required String title,
    required IconData icon,
    required List<Widget> fields,
    Widget? trailing,
    String? warning,
    String? info,
  }) {
    final textColor = TextStyle(color: PBMCTheme.motherTextPrimary);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.motherCardLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: PBMCTheme.motherPrimary, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: textColor.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (trailing != null) ...[const Spacer(), trailing],
              ],
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 16, runSpacing: 16, children: fields),
            if (warning != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_outlined,
                      color: Colors.amber,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        warning,
                        style: darkText.copyWith(color: Colors.amber),
                      ),
                    ),
                  ],
                ),
              ),
            if (info != null)
              Padding(
                padding: EdgeInsets.only(top: warning != null ? 4 : 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.lightBlue[200],
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        info,
                        style: darkText.copyWith(
                          color: PBMCTheme.motherSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required String label,
    required String hint,
    required FormFieldSetter<String> onSaved,
    required FormFieldValidator<String> validator,
    String? suffix,
    double width = 120,
  }) {
    return SizedBox(
      width: width,
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: darkText,
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[600]),
          suffixText: suffix,
          suffixStyle: darkText,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: PBMCTheme.motherPrimary.withOpacity(0.3),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: PBMCTheme.motherPrimary.withOpacity(0.5),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: PBMCTheme.motherPrimary, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        style: darkText,
        keyboardType: TextInputType.number,
        onSaved: onSaved,
        validator: validator,
      ),
    );
  }

  // ---------- Validators ----------
  String? _validateBP(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = int.tryParse(v);
    if (n == null) return 'Invalid number';
    if (n < 30 || n > 250) return 'Unrealistic value';
    return null;
  }

  String? _validateTemp(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = double.tryParse(v);
    if (n == null) return 'Invalid number';
    if (_isCelsius && (n < 30 || n > 45)) return 'Unrealistic';
    if (!_isCelsius && (n < 86 || n > 113)) return 'Unrealistic';
    return null;
  }

  String? _validateHR(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = int.tryParse(v);
    if (n == null) return 'Invalid number';
    if (n < 30 || n > 200) return 'Unrealistic value';
    return null;
  }

  String? _validateRR(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = int.tryParse(v);
    if (n == null) return 'Invalid number';
    if (n < 6 || n > 40) return 'Unrealistic value';
    return null;
  }

  // ---------- Save ----------
  Future<void> _saveVitals() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    // Return temp in °C
    final tempC = _temperature == null
        ? null
        : (_isCelsius ? _temperature! : (_temperature! - 32) * 5 / 9);

    setState(() => _saving = true);
    try {
      await widget.onSave(
        _systolic,
        _diastolic,
        tempC,
        _heartRate,
        _respiratoryRate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Vitals saved successfully',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: PBMCTheme.primaryColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Save failed: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
