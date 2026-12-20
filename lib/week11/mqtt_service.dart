import 'dart:async';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'config.dart';

/// The phone's connection to the broker (the phone acts as the wearable's gateway).
class MqttService {
  MqttServerClient? _client;
  StreamSubscription? _updates;

  bool get connected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  /// Connect to the broker at [kHost]:[kMqttPort], subscribe to [kTopic] at [qos],
  /// and pass the text of every message to [onText].
  Future<void> connect(MqttQos qos, void Function(String text) onText) async {
    await disconnect();

    // TODO 1: connect the phone to the broker and subscribe.
    //   1. Create the client:  MqttServerClient(kHost, kClientId), then set .port = kMqttPort
    //   2. Use MQTT 3.1.1 (setProtocolV311()) and keepAlivePeriod = 20
    //   3. connectionMessage = MqttConnectMessage().withClientIdentifier(kClientId).startClean()
    //   4. await client.connect(); throw an Exception unless
    //      client.connectionStatus?.state == MqttConnectionState.connected
    //   5. _client = client; then _listen(onText);   (listen BEFORE subscribing)
    //   6. Wait for the broker's SUBACK (a sent SUBSCRIBE is not yet a confirmed one):
    //      a. create a Completer<void>;
    //      b. FIRST set client.onSubscribed to complete it when the topic is kTopic;
    //      c. THEN call client.subscribe(kTopic, qos);
    //      d. await the completer's future with a 5 s timeout before returning.
    //      (dart:async is already imported.)

    // 1. Create the client. kHost is 10.0.2.2 on the emulator (= the laptop).
    final client = MqttServerClient(kHost, kClientId);
    client.port = kMqttPort;

    // 2. MQTT 3.1.1, and a PINGREQ every 20 s if nothing else is sent,
    //    so the broker notices quickly if the phone disappears.
    client.setProtocolV311();
    client.keepAlivePeriod = 20;
    client.logging(on: false);

    // 3. CONNECT packet: our client ID, and a clean session (no old
    //    subscriptions or queued messages from an earlier run).
    client.connectionMessage =
        MqttConnectMessage().withClientIdentifier(kClientId).startClean();

    // 4. Connect and check that the broker answered CONNACK "accepted".
    try {
      await client.connect();
    } catch (e) {
      client.disconnect();
      throw Exception('MQTT connect failed: $e');
    }
    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      final status = client.connectionStatus;
      client.disconnect();
      throw Exception('MQTT connect failed: $status');
    }

    // 5. Keep the client and start listening BEFORE subscribing, so a
    //    message that arrives right after the SUBACK is not missed.
    _client = client;
    _listen(onText);

    // 6. Subscribe and wait for the broker's SUBACK.
    final subscribed = Completer<void>();
    client.onSubscribed = (String topic) {
      if (topic == kTopic && !subscribed.isCompleted) subscribed.complete();
    };
    client.subscribe(kTopic, qos);
    await subscribed.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => throw TimeoutException('No SUBACK for $kTopic'),
    );
  }

  /// Provided: passes the text of every received PUBLISH to [onText].
  void _listen(void Function(String text) onText) {
    _updates = _client!.updates!.listen((batch) {
      for (final m in batch) {
        final msg = m.payload as MqttPublishMessage;
        onText(MqttPublishPayload.bytesToStringAsString(msg.payload.message));
      }
    });
  }

  Future<void> disconnect() async {
    await _updates?.cancel();
    _updates = null;
    _client?.disconnect();
    _client = null;
  }
}
