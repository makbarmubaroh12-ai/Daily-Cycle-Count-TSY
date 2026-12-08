class AppSettings {
  final String webAppUrl;
  final String apiKey;
  final String counterName;
  final bool autoSyncWhenOnline;
  final DateTime? lastPullAt;

  const AppSettings({
    this.webAppUrl = '',
    this.apiKey = '',
    this.counterName = '',
    this.autoSyncWhenOnline = true,
    this.lastPullAt,
  });

  bool get isConfigured => webAppUrl.trim().isNotEmpty;

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      webAppUrl: (json['webAppUrl'] ?? '').toString(),
      apiKey: (json['apiKey'] ?? '').toString(),
      counterName: (json['counterName'] ?? '').toString(),
      autoSyncWhenOnline: json['autoSyncWhenOnline'] ?? true,
      lastPullAt: json['lastPullAt'] != null
          ? DateTime.tryParse(json['lastPullAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'webAppUrl': webAppUrl,
      'apiKey': apiKey,
      'counterName': counterName,
      'autoSyncWhenOnline': autoSyncWhenOnline,
      'lastPullAt': lastPullAt?.toIso8601String(),
    };
  }

  AppSettings copyWith({
    String? webAppUrl,
    String? apiKey,
    String? counterName,
    bool? autoSyncWhenOnline,
    DateTime? lastPullAt,
  }) {
    return AppSettings(
      webAppUrl: webAppUrl ?? this.webAppUrl,
      apiKey: apiKey ?? this.apiKey,
      counterName: counterName ?? this.counterName,
      autoSyncWhenOnline: autoSyncWhenOnline ?? this.autoSyncWhenOnline,
      lastPullAt: lastPullAt ?? this.lastPullAt,
    );
  }
}
