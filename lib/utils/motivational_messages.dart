import 'dart:math';

class MotivationalMessages {
  static final List<String> messages = [
    '¡Excelente trabajo! 💪',
    '¡Vas por buen camino! 🌟',
    '¡Sigue así! Cada día mejoras más 🎯',
    '¡Tu constancia es admirable! 👏',
    '¡No te rindas, estás progresando! 🚀',
    '¡Eres increíble! Cada ejercicio cuenta 💜',
    '¡Tu dedicación da frutos! 🌱',
    '¡Paso a paso llegarás a tu meta! 🏆',
    '¡Hoy es un gran día para sonreír! 😊',
    '¡Tu esfuerzo vale la pena! ✨',
  ];

  static String getRandom() {
    final random = Random();
    return messages[random.nextInt(messages.length)];
  }

  static String getForProgress(double improvementPercentage) {
    if (improvementPercentage > 50) {
      return '¡Increíble! Has mejorado un ${improvementPercentage.toStringAsFixed(0)}% 🎉';
    } else if (improvementPercentage > 25) {
      return '¡Vas muy bien! ${improvementPercentage.toStringAsFixed(0)}% de mejora 💪';
    } else if (improvementPercentage > 10) {
      return 'Buen progreso: ${improvementPercentage.toStringAsFixed(0)}% ⭐';
    } else {
      return 'Sigue practicando, ¡cada día cuenta! 🌟';
    }
  }

  static String getForStreak(int streak) {
    if (streak >= 30) {
      return '¡30 días consecutivos! Eres un campeón 🏅';
    } else if (streak >= 14) {
      return '¡2 semanas seguidas! ¡Imparable! 🔥';
    } else if (streak >= 7) {
      return '¡Una semana completa! ¡Sigue así! 💜';
    } else if (streak >= 3) {
      return '¡$streak días seguidos! ¡Excelente! ⭐';
    } else {
      return getRandom();
    }
  }
}

