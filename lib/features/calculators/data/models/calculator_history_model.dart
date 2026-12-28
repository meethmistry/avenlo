import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum CalculatorType {
  emi('EMI'),
  sip('SIP'),
  lumpsum('lumpsum'),
  fd('FD'),
  rd('RD'),
  gst('GST'),
  simpleInterest('simple_interest'),
  compoundInterest('compound_interest'),
  inflation('inflation'),
  discount('discount');

  const CalculatorType(this.dbValue);
  final String dbValue;

  static CalculatorType fromDb(String value) =>
      CalculatorType.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class CalculatorHistory {
  CalculatorHistory({
    String? id,
    required this.calculatorType,
    required this.inputData,
    required this.resultData,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory CalculatorHistory.fromMap(Map<String, Object?> map) =>
      CalculatorHistory(
        id: map['id'] as String,
        calculatorType: CalculatorType.fromDb(map['calculator_type'] as String),
        inputData: Map<String, dynamic>.from(
          jsonDecode(map['input_data'] as String) as Map,
        ),
        resultData: Map<String, dynamic>.from(
          jsonDecode(map['result_data'] as String) as Map,
        ),
        createdAt: map['created_at'] as int,
      );

  final String id;
  final CalculatorType calculatorType;
  final Map<String, dynamic> inputData;
  final Map<String, dynamic> resultData;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'calculator_type': calculatorType.dbValue,
    'input_data': jsonEncode(inputData),
    'result_data': jsonEncode(resultData),
    'created_at': createdAt,
  };
}
