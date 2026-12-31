/// The lessons. Each pair is (English, Hindi). The numbers come from the stock API.
library;

typedef Words = (String, String);

class Lesson {
  const Lesson({
    required this.id,
    required this.name,
    required this.indicator,
    required this.question,
    required this.idea,
    required this.play,
    required this.read,
    required this.fooled,
  });

  /// The name the stock API uses in /lesson/{id}.
  final String id;
  final String name;

  /// The name the stock API uses in its list of technicals.
  final String indicator;
  final Words question, idea, play, read, fooled;
}

const lessons = [
  Lesson(
    id: 'rsi',
    name: 'RSI',
    indicator: 'Relative Strength Index',
    question: ('How far has it been stretched?', 'यह कितना खिंच चुका है?'),
    idea: (
      'The further you pull a rubber band, the harder it pulls back. RSI measures how far a price has been stretched, from 0 to 100.',
      'रबर बैंड को जितना खींचो, वह उतने ज़ोर से वापस आता है। RSI बताता है कि दाम कितना खिंच चुका है, 0 से 100 के बीच।'
    ),
    play: ('Pull the ball up or down, then let go.', 'गेंद को ऊपर या नीचे खींचें, फिर छोड़ दें।'),
    read: (
      'Above 70, the price rose fast. Below 30, it fell fast. Drag across the chart to find both.',
      '70 से ऊपर मतलब दाम तेज़ी से चढ़ा। 30 से नीचे मतलब तेज़ी से गिरा। चार्ट पर उँगली फिराकर दोनों ढूँढें।'
    ),
    fooled: (
      'In a strong rise, RSI can stay above 70 for weeks while the price keeps climbing. The band often stretches further than you expect.',
      'मज़बूत तेज़ी में RSI हफ़्तों तक 70 से ऊपर रह सकता है और दाम चढ़ता रहता है। बैंड अक्सर उम्मीद से ज़्यादा खिंचता है।'
    ),
  ),
  Lesson(
    id: 'macd',
    name: 'MACD',
    indicator: 'MACD',
    question: ('Is the move gaining speed?', 'क्या रफ़्तार बढ़ रही है?'),
    idea: (
      'Two runners chase the price. The quick one follows every turn, the slow one takes its time. MACD is the gap between them.',
      'दो धावक दाम का पीछा कर रहे हैं। तेज़ वाला हर मोड़ पर मुड़ता है, धीमा वाला वक़्त लेता है। दोनों के बीच का फ़ासला ही MACD है।'
    ),
    play: ('Drag the price and watch the gap open.', 'दाम को खींचें और फ़ासला खुलते देखें।'),
    read: (
      'The signal line is MACD’s own average. When MACD is above it, the move up is gaining speed. Each point is one week.',
      'सिग्नल लाइन MACD का अपना औसत है। जब MACD उसके ऊपर हो, तो ऊपर की चाल तेज़ हो रही है। हर बिंदु एक हफ़्ता है।'
    ),
    fooled: (
      'When a stock goes nowhere, the two lines cross again and again. Every cross looks like a signal, and most of them mean nothing.',
      'जब शेयर कहीं नहीं जा रहा होता, तो दोनों लाइनें बार-बार एक-दूसरे को काटती हैं। हर बार संकेत लगता है, पर ज़्यादातर का कोई मतलब नहीं होता।'
    ),
  ),
  Lesson(
    id: 'stochastic',
    name: 'Stochastic',
    indicator: 'Stochastic Oscillator',
    question: ('Which floor is the price on?', 'दाम कौन सी मंज़िल पर है?'),
    idea: (
      'Think of a lift. The lowest price of the last 14 days is the ground floor, and the highest is the top. Stochastic says how far up the lift is.',
      'एक लिफ़्ट सोचें। पिछले 14 दिनों का सबसे कम दाम ज़मीनी मंज़िल है, और सबसे ज़्यादा दाम सबसे ऊपर की। Stochastic बताता है कि लिफ़्ट कितनी ऊपर है।'
    ),
    play: ('Move the lift between the floors.', 'लिफ़्ट को मंज़िलों के बीच चलाएँ।'),
    read: (
      'Above 70, the price is near the top of its last 14 days. Below 30, it is near the bottom.',
      '70 से ऊपर मतलब दाम पिछले 14 दिनों के ऊपरी हिस्से में है। 30 से नीचे मतलब निचले हिस्से में।'
    ),
    fooled: (
      'The building can get taller. What was the top floor this month may be halfway up next month.',
      'इमारत और ऊँची हो सकती है। इस महीने की सबसे ऊपरी मंज़िल अगले महीने बीच की मंज़िल हो सकती है।'
    ),
  ),
  Lesson(
    id: 'donchian',
    name: 'Donchian',
    indicator: 'Donchian Channel',
    question: ('Is it at the edge of its room?', 'क्या यह अपने कमरे के किनारे पर है?'),
    idea: (
      'Draw one line at the highest price of the last 20 days and one at the lowest. That is the room the price has been living in.',
      'पिछले 20 दिनों के सबसे ऊँचे दाम पर एक लाइन खींचें और सबसे कम दाम पर एक। दाम इसी कमरे में रह रहा है।'
    ),
    play: ('Drag the last day. Push past the ceiling and the room grows.', 'आख़िरी दिन को खींचें। छत के पार धकेलें तो कमरा बड़ा हो जाएगा।'),
    read: (
      'The lower line shows where the price is in its room: 0 is the floor and 100 is the ceiling.',
      'नीचे की लाइन बताती है कि दाम कमरे में कहाँ है: 0 फ़र्श है और 100 छत।'
    ),
    fooled: (
      'Some traders sell at the ceiling, expecting a fall. Others buy there, hoping for a breakout. Epiquity reads it the first way, and both are often wrong.',
      'कुछ लोग छत पर बेचते हैं, गिरावट की उम्मीद में। कुछ वहीं ख़रीदते हैं, ब्रेकआउट की उम्मीद में। Epiquity पहले तरीके से पढ़ता है, और दोनों अक्सर ग़लत होते हैं।'
    ),
  ),
  Lesson(
    id: 'cmf',
    name: 'Money flow',
    indicator: 'Chaikin Money Flow',
    question: ('Is money coming in or going out?', 'पैसा आ रहा है या जा रहा है?'),
    idea: (
      'Picture a water tank. A busy week that closes near its high pours water in. A busy week that closes near its low drains it.',
      'पानी की एक टंकी सोचें। भारी सौदों वाला हफ़्ता ऊँचाई के पास बंद हो तो पानी भरता है। निचले स्तर के पास बंद हो तो पानी निकलता है।'
    ),
    play: ('Hold a button to fill or drain the tank.', 'टंकी भरने या ख़ाली करने के लिए बटन दबाए रखें।'),
    read: (
      'Above 0.05, money has been coming in over 20 weeks. Below −0.05, it has been leaving.',
      '0.05 से ऊपर मतलब 20 हफ़्तों से पैसा आ रहा है। −0.05 से नीचे मतलब पैसा जा रहा है।'
    ),
    fooled: (
      'It only looks at where each week closed. One week of very heavy trading can tilt it for months.',
      'यह सिर्फ़ यह देखता है कि हर हफ़्ता कहाँ बंद हुआ। बहुत भारी सौदों वाला एक हफ़्ता इसे महीनों तक झुका सकता है।'
    ),
  ),
];

Lesson? lessonFor(String indicator) => lessons.where((l) => l.indicator == indicator).firstOrNull;
