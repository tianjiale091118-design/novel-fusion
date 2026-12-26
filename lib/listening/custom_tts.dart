import 'dart:typed_data';

import 'cache.dart' show SpeechCancellation, SpeechVoice;
import 'models.dart' show ListeningSource;

class CustomSpeechConfig {
  const CustomSpeechConfig({
    this.namespace = 'custom',
    this.voiceId = 'default',
    this.locale = 'zh-CN',
    this.displayName = '自定义语音',
  });

  final String namespace;
  final String voiceId;
  final String locale;
  final String displayName;

  SpeechVoice get voice => SpeechVoice(
        id: voiceId,
        name: displayName,
        locale: locale,
        engine: namespace,
        source: ListeningSource.custom,
      );
}

class CustomSpeechSettings {
  CustomSpeechSettings();

  CustomSpeechConfig? config;

  Future<void> load() async {}
}

class CustomSpeechClient {
  CustomSpeechClient();

  Future<Uint8List> synthesize(
    String text,
    CustomSpeechConfig config,
    SpeechCancellation cancellation,
  ) {
    throw UnsupportedError('当前源码构建未包含自定义 TTS 模块');
  }
}
