import 'package:flutter_test/flutter_test.dart';
import 'package:poolamo/core/sms_parser.dart';

void main() {
  final banks = [
    const SmsBank(
      nameFa: 'ملی',
      nameEn: 'bank_melli',
      keys: 'ملی,مفید',
      url: 'bmellat.ir',
      sender: 'Bank Melli,MofidCard,09830009417',
    ),
    const SmsBank(
      nameFa: 'پاسارگاد',
      nameEn: 'bank_pasargad',
      keys: 'پاسارگاد,سرزمین هوشمند پاد',
      url: 'bankpasargad.com',
      sender: 'B.Pasargad,009850009000',
    ),
  ];

  SmsParser parser() => SmsParser(banks: banks);

  test('پیامک واریز بانکی → درآمد با مبلغ صحیح', () {
    final r = parser().parse(
      text: 'بانک ملی\nواریز به حساب 1234-5678\nمبلغ: 250,000 ریال\nکد 9876',
      sender: '09830009417',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: false,
      monetaryUnitFactor: 1,
    );
    expect(r.kind, SmsKind.bank);
    expect(r.bankName, 'ملی');
    expect(r.isIncome, true);
    expect(r.price, 250000);
  });

  test('پیامک برداشت → هزینه', () {
    final r = parser().parse(
      text: 'بانک پاسارگاد\nبرداشت از حساب 9876543210\nمبلغ 1,200,000 ریال',
      sender: '009850009000',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: false,
      monetaryUnitFactor: 1,
    );
    expect(r.kind, SmsKind.bank);
    expect(r.isIncome, false);
    expect(r.price, 1200000);
  });

  test('پیامک رمز پویا بانکی محسوب نمی‌شود', () {
    final r = parser().parse(
      text: 'بانک ملی\nرمز پویا: 483921\nاین رمز را در اختیار هیچکس قرار ندهید',
      sender: '09830009417',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: true,
      monetaryUnitFactor: 1,
    );
    expect(r.kind, SmsKind.password);
  });

  test('پیامک قبض برق → نوع و مبلغ', () {
    final r = parser().parse(
      text: 'قبض برق\nشناسه قبض: 1234567829\nشناسه پرداخت: 9876543210\nمبلغ 145,000 ریال',
      sender: '190',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: false,
      monetaryUnitFactor: 1,
    );
    expect(r.kind, SmsKind.bill);
    expect(r.billType, 'برق');
    expect(r.price, 98765000);
  });

  test('واحد تومان مبلغ را تقسیم بر ۱۰ می‌کند', () {
    final r = parser().parse(
      text: 'بانک ملی\nواریز 500,000 ریال',
      sender: '09830009417',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: false,
      monetaryUnitFactor: 0.1,
    );
    expect(r.price, 50000);
  });

  test('متن غیر بانکی نادیده گرفته می‌شود', () {
    final r = parser().parse(
      text: 'لینک distrusted.ir را باز کنید',
      sender: '1000',
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: false,
      monetaryUnitFactor: 1,
    );
    expect(r.kind, SmsKind.none);
  });

  test('استخراج مبلغ با ارقام فارسی', () {
    expect(SmsParser.extractAmount('مبلغ ۲۵۰،۰۰۰ ریال'), '250000');
  });

  test('نرمال‌سازی ارقام و حروف فارسی', () {
    expect(SmsParser.normalizePersian('۱۲۳ ي ك'), '123 ی ک');
  });
}
