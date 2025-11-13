enum HouseBrackmannGrade {
  I, II, III, IV, V, VI;

  String get description {
    switch (this) {
      case HouseBrackmannGrade.I:
        return 'Normal';
      case HouseBrackmannGrade.II:
        return 'Disfunción leve';
      case HouseBrackmannGrade.III:
        return 'Disfunción moderada';
      case HouseBrackmannGrade.IV:
        return 'Disfunción moderadamente severa';
      case HouseBrackmannGrade.V:
        return 'Disfunción severa';
      case HouseBrackmannGrade.VI:
        return 'Parálisis total';
    }
  }

  String get shortDescription {
    switch (this) {
      case HouseBrackmannGrade.I:
        return 'Grado I';
      case HouseBrackmannGrade.II:
        return 'Grado II';
      case HouseBrackmannGrade.III:
        return 'Grado III';
      case HouseBrackmannGrade.IV:
        return 'Grado IV';
      case HouseBrackmannGrade.V:
        return 'Grado V';
      case HouseBrackmannGrade.VI:
        return 'Grado VI';
    }
  }
}

