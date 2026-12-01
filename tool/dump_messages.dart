import 'dart:convert';
import 'dart:io';

import 'package:a2ui_sample/listing_agent.dart';

void main() {
  stdout.writeln(
    jsonEncode({
      'valid': [
        for (final request in ListingRequest.values)
          ...listingProposal(request),
        deleteListingSurface(),
        listingStatus('出品済み'),
      ],
      'invalid': [unknownComponent()],
    }),
  );
}
