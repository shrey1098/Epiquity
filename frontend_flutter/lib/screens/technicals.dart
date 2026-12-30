import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'sampleVideo.dart';

Color signalColor(String status) {
  if (status.contains('Buy')) return Colors.green;
  if (status.contains('Sell')) return Colors.red;
  return Colors.grey;
}

/// The rating for the stock as a whole.
class RatingCard extends StatelessWidget {
  const RatingCard({Key? key, required this.rating}) : super(key: key);
  final Map<String, dynamic> rating;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text('Overall rating', style: GoogleFonts.ubuntu(fontSize: 15)),
        subtitle:
            Text(rating['reason'], style: GoogleFonts.ubuntu(fontSize: 13)),
        trailing: Text(
          rating['status'],
          style: GoogleFonts.ubuntu(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: signalColor(rating['status']),
          ),
        ),
      ),
    );
  }
}

/// One indicator. Tap it to see the signal, the reason for it and the lesson.
class IndicatorTile extends StatelessWidget {
  const IndicatorTile({Key? key, required this.name, required this.indicator})
      : super(key: key);
  final String name;
  final Map<String, dynamic> indicator;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.ubuntu(fontSize: 15);
    final num? value = indicator['value'];
    final String status = indicator['status'];

    return ExpansionTile(
      leading: const Icon(Icons.arrow_drop_down, color: Colors.orange),
      title: Text(name, style: style),
      trailing: Text(value?.toStringAsFixed(2) ?? '–', style: style),
      children: [
        Card(
          color: Colors.grey[200],
          child: Column(
            children: [
              ListTile(
                title: Text('Recommendation', style: style),
                trailing: Text(
                  status,
                  style: style.copyWith(color: signalColor(status)),
                ),
              ),
              ListTile(
                title: Text('Why "$status"?', style: style),
                subtitle: Text(indicator['reason'], style: style),
              ),
              ListTile(
                title: Text('Learn $name in 5 minutes', style: style),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.orange,
                  size: 15,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => VideoPage()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
