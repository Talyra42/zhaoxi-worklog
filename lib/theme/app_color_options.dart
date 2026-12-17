import 'package:flutter/material.dart';

/// 用户可选择的主题强调色。
///
/// `system` 不是固定色：Android 12+ 会读取系统壁纸强调色，读取不到时回退到松绿。
@immutable
class AppColorOption {
  const AppColorOption({
    required this.id,
    required this.label,
    required this.seed,
  });

  final String id;
  final String label;
  final Color seed;

  bool get isSystem => id == kSystemColorId;
}

const String kSystemColorId = 'system';
const String kPineColorId = 'pine';
const Color kFallbackSeedColor = Color(0xFF1D4B3D);
const Color kOceanSeedColor = Color(0xFF2E6FA8);
const Color kVioletSeedColor = Color(0xFF7652B5);
const Color kRoseSeedColor = Color(0xFFB44A70);
const Color kAmberSeedColor = Color(0xFFB77920);

const AppColorOption kSystemColorOption = AppColorOption(
  id: kSystemColorId,
  label: '跟随系统',
  seed: kFallbackSeedColor,
);

const AppColorOption kPineColorOption = AppColorOption(
  id: kPineColorId,
  label: '松绿',
  seed: kFallbackSeedColor,
);

const List<AppColorOption> kPresetColorOptions = [
  kPineColorOption,
  AppColorOption(id: 'ocean', label: '海蓝', seed: kOceanSeedColor),
  AppColorOption(id: 'violet', label: '靛紫', seed: kVioletSeedColor),
  AppColorOption(id: 'rose', label: '玫红', seed: kRoseSeedColor),
  AppColorOption(id: 'amber', label: '琥珀', seed: kAmberSeedColor),
];

const List<AppColorOption> kAllColorOptions = [
  kSystemColorOption,
  ...kPresetColorOptions,
];

AppColorOption appColorOptionById(String id) {
  for (final option in kAllColorOptions) {
    if (option.id == id) return option;
  }
  return kSystemColorOption;
}

bool isKnownColorOptionId(String id) {
  return kAllColorOptions.any((option) => option.id == id);
}
