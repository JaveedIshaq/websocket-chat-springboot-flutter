class Message {
  final String sender;
  final String content;
  final DateTime? timeStamp;

  Message({required this.sender, required this.content, this.timeStamp});

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      sender: json['sender'] ?? 'Unknown',
      content: json['content'] ?? '',
      timeStamp: json['timeStamp'] != null
          ? DateTime.tryParse(json['timeStamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'sender': sender, 'content': content};
  }
}
