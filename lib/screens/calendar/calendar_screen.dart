import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedTime;
  int _currentMonth = DateTime.now().month;
  int _currentYear = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.arrow_back_ios_new, size: 18),
          ),
        ),
        title: const Text(
          'Calendario',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCalendar(),
            const SizedBox(height: 24),
            _buildSectionTitle('Mañana'),
            const SizedBox(height: 12),
            _buildTimeSection(
              icon: '☀️',
              period: '9:00 AM - 12:30 PM',
              times: [
                '9:00 AM',
                '9:30 AM',
                '10:00 AM',
                '10:30 AM',
                '11:00 AM',
                '11:30 AM'
              ],
              availableTimes: ['9:00 AM', '9:30 AM', '10:00 AM', '10:30 AM'],
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('Tarde'),
            const SizedBox(height: 12),
            _buildTimeSection(
              icon: '🌤️',
              period: '12:00 PM - 13:30 PM',
              times: [
                '12:00 PM',
                '12:30 PM',
                '13:00 PM',
                '13:30 PM',
                '14:00 PM',
                '14:30 PM'
              ],
              availableTimes: ['12:00 PM', '12:30 PM', '13:00 PM', '13:30 PM'],
            ),
            const SizedBox(height: 32),
            _buildPracticeButton(),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Más días para sonreír',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMonthHeader(),
          const SizedBox(height: 20),
          _buildWeekdays(),
          const SizedBox(height: 12),
          _buildDays(),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    final monthNames = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre'
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          monthNames[_currentMonth - 1],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Row(
          children: [
            _buildMonthNavButton(Icons.chevron_left, () {
              setState(() {
                if (_currentMonth == 1) {
                  _currentMonth = 12;
                  _currentYear--;
                } else {
                  _currentMonth--;
                }
              });
            }),
            const SizedBox(width: 8),
            _buildMonthNavButton(Icons.chevron_right, () {
              setState(() {
                if (_currentMonth == 12) {
                  _currentMonth = 1;
                  _currentYear++;
                } else {
                  _currentMonth++;
                }
              });
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildMonthNavButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: Colors.grey[700]),
      ),
    );
  }

  Widget _buildWeekdays() {
    final weekdays = ['Dom', 'Lun', 'Ma', 'Mi', 'Jue', 'Vie', 'Sa'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: weekdays.map((day) {
        return Expanded(
          child: Center(
            child: Text(
              day,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDays() {
    final firstDayOfMonth = DateTime(_currentYear, _currentMonth, 1);
    final lastDayOfMonth = DateTime(_currentYear, _currentMonth + 1, 0);
    final daysInMonth = lastDayOfMonth.day;
    final startWeekday = firstDayOfMonth.weekday % 7;

    final days = <Widget>[];

    // Días del mes anterior
    final prevMonth = _currentMonth == 1 ? 12 : _currentMonth - 1;
    final prevYear = _currentMonth == 1 ? _currentYear - 1 : _currentYear;
    final lastDayOfPrevMonth = DateTime(prevYear, prevMonth + 1, 0).day;

    for (int i = startWeekday - 1; i >= 0; i--) {
      days.add(_buildDayCell(
        lastDayOfPrevMonth - i,
        isOtherMonth: true,
      ));
    }

    // Días del mes actual
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_currentYear, _currentMonth, day);
      final isSelected = date.day == _selectedDate.day &&
          date.month == _selectedDate.month &&
          date.year == _selectedDate.year;
      final isToday = date.day == DateTime.now().day &&
          date.month == DateTime.now().month &&
          date.year == DateTime.now().year;

      days.add(_buildDayCell(
        day,
        isSelected: isSelected,
        isToday: isToday,
        onTap: () {
          setState(() {
            _selectedDate = date;
          });
        },
      ));
    }

    // Días del siguiente mes
    final remainingDays = 42 - days.length;
    for (int day = 1; day <= remainingDays; day++) {
      days.add(_buildDayCell(
        day,
        isOtherMonth: true,
      ));
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: days,
    );
  }

  Widget _buildDayCell(
    int day, {
    bool isSelected = false,
    bool isToday = false,
    bool isOtherMonth = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: isOtherMonth ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF9b59b6), Color(0xFF8e44ad)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          border: isToday && !isSelected
              ? Border.all(color: const Color(0xFF9b59b6), width: 2)
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isOtherMonth
                  ? Colors.grey[300]
                  : isSelected
                      ? Colors.white
                      : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTimeSection({
    required String icon,
    required String period,
    required List<String> times,
    required List<String> availableTimes,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                icon,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Text(
                period,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: times.length,
            itemBuilder: (context, index) {
              final time = times[index];
              final isAvailable = availableTimes.contains(time);
              final isSelected = _selectedTime == time;

              return _buildTimeSlot(
                time: time,
                isAvailable: isAvailable,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    _selectedTime = time;
                  });
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlot({
    required String time,
    required bool isAvailable,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF9b59b6), Color(0xFF8e44ad)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected
              ? null
              : isAvailable
                  ? const Color(0xFFe8f5e9)
                  : Colors.grey[100],
          border: Border.all(
            color: isSelected ? const Color(0xFF9b59b6) : Colors.transparent,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            time,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? Colors.white
                  : isAvailable
                      ? const Color(0xFF4caf50)
                      : Colors.grey[600],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPracticeButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF9b59b6), Color(0xFF8e44ad)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9b59b6).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (_selectedTime != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Práctica agendada para ${_selectedDate.day}/${_selectedDate.month} a las $_selectedTime',
                  ),
                  backgroundColor: const Color(0xFF9b59b6),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Por favor selecciona un horario'),
                ),
              );
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: Text(
                'Practíca Ahora',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
