// lib/screens/main_screen.dart
// Gemini 코드 활용

import 'package:flutter/material.dart';
import 'dart:async';
import '../models/data_models.dart';
import '../data/schedule_data.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  DateTime currentTime = DateTime.now().toUtc().add(const Duration(hours: 9));
  late Timer _timer;
  int _currentIndex = 0;
  late int _selectedWeekday; 

  // 색상 변수
  final Color darkNavy = const Color(0xFF1B263B);
  final Color forsythiaYellow = const Color(0xFFFFD500);

  @override
  void initState() {
    super.initState();
    _selectedWeekday = (currentTime.weekday > 5) ? 1 : currentTime.weekday;
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      setState(() {
        currentTime = DateTime.now().toUtc().add(const Duration(hours: 9));
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // ✨ [신규 핵심 로직] 특정 날짜의 '진짜 예약 가능한 시간'만 걸러내는 함수
  List<String> _getAvailableTimeSlots(String roomName, DateTime date) {
    final List<String> allSlots = [
      '09:00 - 11:00', '11:00 - 13:00', '13:00 - 15:00',
      '15:00 - 17:00', '17:00 - 19:00', '19:00 - 21:00'
    ];
    
    Classroom room = classrooms.firstWhere((c) => c.name == roomName);
    
    // 1. 해당 날짜(요일)의 정규 수업 목록 가져오기
    List<Lecture> todaysLectures = room.schedule.where((l) => l.dayOfWeek == date.weekday).toList();
    
    // 2. 해당 날짜에 이미 다른 학생이 예약한 내역 가져오기
    List<Reservation> todaysReservations = globalReservations.where((r) => 
      r.roomName == roomName && r.date.year == date.year && r.date.month == date.month && r.date.day == date.day
    ).toList();

    // 3. 겹치는 시간이 없는 깨끗한 슬롯만 걸러내기
    return allSlots.where((slot) {
      int slotStart = int.parse(slot.substring(0, 2)) * 60 + int.parse(slot.substring(3, 5));
      int slotEnd = int.parse(slot.substring(8, 10)) * 60 + int.parse(slot.substring(11, 13));

      // 수업 시간과 겹치는지 확인
      bool conflictWithLecture = todaysLectures.any((l) => !(slotEnd <= l.startMin || slotStart >= l.endMin));
      // 다른 사람의 예약과 겹치는지 확인
      bool conflictWithReservation = todaysReservations.any((r) => r.time == slot);

      return !conflictWithLecture && !conflictWithReservation;
    }).toList();
  }

  void _startBookingFlow(BuildContext context, String roomName) async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      helpText: '$roomName 예약 날짜 선택',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: darkNavy,
              onPrimary: Colors.white,
              onSurface: darkNavy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate == null) return;
    if (!mounted) return;
    
    // 사용자가 선택한 날짜를 바탕으로 예약 가능한 시간 리스트 뽑기
    final List<String> availableTimeSlots = _getAvailableTimeSlots(roomName, selectedDate);
    String? selectedTimeSlot;

    final nameController = TextEditingController();
    final idController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 24, left: 24, right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$roomName 예약 신청', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkNavy)),
                  const SizedBox(height: 8),
                  Text(
                    '선택된 날짜: ${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 15, color: Colors.black54, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 24),
                  
                  // 시간 선택 토글
                  const Text('사용 희망 시간', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 12),
                  
                  // ✨ 비어있는 시간이 없을 때의 처리
                  availableTimeSlots.isEmpty 
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                        child: const Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.redAccent),
                            SizedBox(width: 8),
                            Expanded(child: Text('해당 날짜는 꽉 차서 예약할 수 없습니다.', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
                          ],
                        ),
                      )
                    : Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: availableTimeSlots.map((slot) {
                          bool isSelected = selectedTimeSlot == slot;
                          return ChoiceChip(
                            label: Text(slot),
                            selected: isSelected,
                            onSelected: (bool selected) {
                              setModalState(() {
                                selectedTimeSlot = selected ? slot : null;
                              });
                            },
                            selectedColor: forsythiaYellow,
                            backgroundColor: Colors.grey.shade100,
                            labelStyle: TextStyle(
                              color: isSelected ? darkNavy : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            showCheckmark: false,
                          );
                        }).toList(),
                      ),
                  
                  const SizedBox(height: 20),
                  TextField(
                    controller: nameController,
                    style: TextStyle(color: darkNavy),
                    decoration: InputDecoration(
                      labelText: '이름', labelStyle: const TextStyle(color: Colors.black54),
                      hintText: '이름을 입력하세요', hintStyle: const TextStyle(color: Colors.black26),
                      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: darkNavy, width: 2), borderRadius: BorderRadius.circular(12)),
                      prefixIcon: Icon(Icons.person, color: darkNavy),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: idController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: darkNavy),
                    decoration: InputDecoration(
                      labelText: '학번', labelStyle: const TextStyle(color: Colors.black54),
                      hintText: '학번을 입력하세요', hintStyle: const TextStyle(color: Colors.black26),
                      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: darkNavy, width: 2), borderRadius: BorderRadius.circular(12)),
                      prefixIcon: Icon(Icons.badge, color: darkNavy),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      // 비어있는 시간이 없으면 예약 버튼 비활성화 (null)
                      onPressed: availableTimeSlots.isEmpty ? null : () {
                        if (selectedTimeSlot == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('사용 희망 시간을 선택해주세요.')));
                          return;
                        }
                        if (nameController.text.isEmpty || idController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('이름과 학번을 모두 입력해주세요.')));
                          return;
                        }

                        setState(() {
                          globalReservations.add(Reservation(
                            roomName: roomName,
                            date: selectedDate,
                            time: selectedTimeSlot!,
                            studentName: nameController.text,
                            studentId: idController.text,
                          ));
                        });
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${nameController.text}님, 예약 신청 완료!'), backgroundColor: darkNavy),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: darkNavy,
                        foregroundColor: forsythiaYellow,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('예약 신청 완료', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // 1번 탭: 메인 홈
  Widget _buildHomeTab() {
    int currentDayOfWeek = currentTime.weekday;
    int currentTotalMinutes = currentTime.hour * 60 + currentTime.minute;
    final List<String> weekDays = ['월', '화', '수', '목', '금', '토', '일'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: darkNavy,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: darkNavy.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('현재 시각', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 4),
                  // ✨ 글자 색상을 흰색으로 변경
                  Text('${weekDays[currentTime.weekday - 1]}요일 ${currentTime.hour.toString().padLeft(2, '0')}:${currentTime.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
                ],
              ),
              Icon(Icons.access_time_filled, color: forsythiaYellow, size: 48),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text('실시간 강의실 현황', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkNavy)),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: classrooms.length,
            itemBuilder: (context, index) {
              var room = classrooms[index];
              var ongoingLecture = room.getCurrentLecture(currentDayOfWeek, currentTotalMinutes);
              bool isAvailable = ongoingLecture == null;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: darkNavy, 
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: darkNavy.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(room.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isAvailable ? forsythiaYellow.withOpacity(0.15) : Colors.white10,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isAvailable ? forsythiaYellow : Colors.white30),
                            ),
                            child: Row(
                              children: [
                                Icon(isAvailable ? Icons.check_circle : Icons.cancel, size: 14, color: isAvailable ? forsythiaYellow : Colors.white54),
                                const SizedBox(width: 4),
                                Text(isAvailable ? '사용 가능' : '사용 중', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isAvailable ? forsythiaYellow : Colors.white54)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(isAvailable ? '현재 진행 중인 수업이 없습니다.' : '수업명: ${ongoingLecture!.subject}', style: const TextStyle(color: Colors.white70, fontSize: 15))),
                          if (isAvailable)
                            ElevatedButton(
                              onPressed: () => _startBookingFlow(context, room.name),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: forsythiaYellow,
                                foregroundColor: darkNavy,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text('예약하기', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 2번 탭: 요일별 시간표
  Widget _buildTimetableTab() {
    final List<String> weekDays = ['월', '화', '수', '목', '금'];
    
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: List.generate(5, (index) {
              int day = index + 1; 
              bool isSelected = _selectedWeekday == day;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text('${weekDays[index]}요일', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isSelected ? darkNavy : Colors.black54)),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    setState(() { _selectedWeekday = day; });
                  },
                  selectedColor: forsythiaYellow,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: isSelected ? forsythiaYellow : Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  showCheckmark: false,
                ),
              );
            }),
          ),
        ),
        
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: classrooms.length,
            itemBuilder: (context, index) {
              var room = classrooms[index];
              var todaysClasses = room.schedule.where((lecture) => lecture.dayOfWeek == _selectedWeekday).toList();
              todaysClasses.sort((a, b) => a.startMin.compareTo(b.startMin));

              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      child: Text(room.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkNavy)),
                    ),
                    if (todaysClasses.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(child: Text('이날은 예정된 수업이 없습니다.', style: TextStyle(color: Colors.black54))),
                      )
                    else
                      ...todaysClasses.map((lecture) {
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('${lecture.startMin ~/ 60}:${(lecture.startMin % 60).toString().padLeft(2, '0')}', style: TextStyle(fontWeight: FontWeight.bold, color: darkNavy)),
                              const Text('|', style: TextStyle(color: Colors.black26, fontSize: 10)),
                              Text('${lecture.endMin ~/ 60}:${(lecture.endMin % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.black54)),
                            ],
                          ),
                          title: Text(lecture.subject, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                          subtitle: const Text('정규수업', style: TextStyle(color: Colors.black54, fontSize: 12)),
                        );
                      }).toList(),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 3번 탭: 내 예약 내역
  Widget _buildMyReservationsTab() {
    if (globalReservations.isEmpty) {
      return const Center(child: Text('신청한 예약이 없습니다.', style: TextStyle(fontSize: 16, color: Colors.black54)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: globalReservations.length,
      itemBuilder: (context, index) {
        final res = globalReservations[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: darkNavy.withOpacity(0.3)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(res.roomName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: darkNavy)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text('날짜: ${res.date.month}월 ${res.date.day}일\n시간: ${res.time}\n신청자: ${res.studentName} (${res.studentId})', style: const TextStyle(height: 1.5, color: Colors.black87)),
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 28),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: Text('예약 취소', style: TextStyle(color: darkNavy, fontWeight: FontWeight.bold)),
                      content: const Text('정말 예약을 취소하시겠습니까?'),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('아니오', style: TextStyle(color: Colors.black54)),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              globalReservations.removeAt(index);
                            });
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('예약이 정상적으로 취소되었습니다.')));
                          },
                          child: const Text('네, 취소합니다', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [_buildHomeTab(), _buildTimetableTab(), _buildMyReservationsTab()];
    final List<String> titles = ['빈 강의실 찾기', '시간표 모아보기', '내 예약 관리'];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(titles[_currentIndex], style: TextStyle(fontWeight: FontWeight.w700, color: darkNavy)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: pages[_currentIndex],
      
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: forsythiaYellow.withOpacity(0.3),
        onDestinationSelected: (int index) {
          setState(() { _currentIndex = index; });
        },
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined, color: Colors.black54), selectedIcon: Icon(Icons.home, color: darkNavy), label: '홈'),
          NavigationDestination(icon: const Icon(Icons.calendar_month_outlined, color: Colors.black54), selectedIcon: Icon(Icons.calendar_month, color: darkNavy), label: '시간표'),
          NavigationDestination(icon: const Icon(Icons.person_outline, color: Colors.black54), selectedIcon: Icon(Icons.person, color: darkNavy), label: '내 예약'),
        ],
      ),
    );
  }
}