// lib/models/data_models.dart
// Gemini 코드 활용

class Lecture {
  final String subject;
  final int dayOfWeek;
  final int startMin;
  final int endMin;

  Lecture(this.subject, this.dayOfWeek, int startH, int startM, int endH, int endM)
      : startMin = startH * 60 + startM,
        endMin = endH * 60 + endM;

  bool isOngoing(int currentDay, int currentMin) {
    return dayOfWeek == currentDay && currentMin >= startMin && currentMin <= endMin;
  }
}

class Classroom {
  final String name;
  final List<Lecture> schedule;

  Classroom({required this.name, required this.schedule});

  Lecture? getCurrentLecture(int currentDay, int currentMin) {
    for (var lecture in schedule) {
      if (lecture.isOngoing(currentDay, currentMin)) {
        return lecture;
      }
    }
    return null;
  }
}

// ✨ 수정된 예약 정보 모델 (time 추가)
class Reservation {
  final String roomName;
  final DateTime date;
  final String time; // 추가됨: 사용 시간
  final String studentName;
  final String studentId;

  Reservation({
    required this.roomName,
    required this.date,
    required this.time,
    required this.studentName,
    required this.studentId,
  });
}

// ✨ 앱 전체에서 공유할 내 예약 리스트 (취소/추가를 쉽게 하기 위함)
final List<Reservation> globalReservations = [];