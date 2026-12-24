/// فهرست بانک‌های ایران — عیناً از آرایه‌های banks/banks_en/bank_keys/
/// banks_url/bank_sender در نسخه اندروید استخراج شده است.
library;

class BankSeed {
  const BankSeed(this.nameFa, this.nameEn, this.keys, this.url, this.sender);

  final String nameFa;
  final String nameEn;
  final String keys;
  final String url;
  final String sender;
}

const List<BankSeed> kBankSeeds = [
  BankSeed('آینده', 'bank_ayande', 'آینده', 'ba24.ir,iranian.cards', 'AyandehBank'),
  BankSeed('بلو', 'bank_blue', 'بلو,بلوبانک,بلو بانک,بلو', 'blubank.com', '09999987641,00989999987641'),
  BankSeed('مرکزی', 'bank_central', 'مرکزی', 'cbi.ir', ''),
  BankSeed('دی', 'bank_dey', 'دی, دی', 'day24.ir', '09830002726'),
  BankSeed('اقتصاد نوین', 'bank_eghtesadnovin', 'اقتصادنوین,اقتصاد نوین,نوین', 'enbank.ir', 'ENBANK,Eghtesad Novin Bank'),
  BankSeed('امداد ولایت', 'bank_emdad_velayat', 'امدادولایت,امداد ولایت', 'sqev.ir', '09830000145,SQEV'),
  BankSeed('گردشگری', 'bank_gardeshgari', 'گردشگری', 'tourismbank.ir', ''),
  BankSeed('حجاج', 'bank_hojaj', 'حجاج', '', ''),
  BankSeed('ایران زمین', 'bank_iranzamin', 'ایران زمین', 'izbank.ir', 'IZBANK,IZ BANK,300069000,98300069000,0098300069000'),
  BankSeed('کار آفرین', 'bank_karafarin', 'کارآفرین,کار آفرین', 'karafarinbank.ir', 'B.Karafarin'),
  BankSeed('کشاورزی', 'bank_keshavarzi', 'کشاورزی', 'bki.ir,bki. ir', 'KESHAVARZI'),
  BankSeed('خاورمیانه', 'bank_khavarmiane', 'خاورمیانه', 'middleeastbank.ir', '09820004861,09820004860'),
  BankSeed('مسکن', 'bank_maskan', 'مسکن', 'bank-maskan.ir', 'Bank Maskan,BANK MASKAN'),
  BankSeed('مهر', 'bank_mehr', 'مهر', 'qmb.ir', 'B.QMEHRIRAN,09830008528,09810008528'),
  BankSeed('ملل', 'bank_melal', 'ملل', 'melalbank.ir', ''),
  BankSeed('ملت', 'bank_mellat', 'ملت', 'bankmellat.ir', 'Bank Mellat,BankMellat'),
  BankSeed('ملی', 'bank_melli', 'ملی,مفید', 'bmi.ir', 'Bank Melli,MofidCard,09830009417'),
  BankSeed('نور', 'bank_noor', 'نور', 'noorbank.ir', ''),
  BankSeed('پارسیان', 'bank_parsian', 'پارسیان', 'parsian-bank.ir', 'PARSIANBANK,0999022318'),
  BankSeed('پاسارگاد', 'bank_pasargad', 'پاسارگاد,سرزمین هوشمند پاد,بانكداري ديجيتالي پاسارگاد', 'bpi.ir', 'B.Pasargad,B.pasargad,009850009000,009830009017,09850009000,09830009017,500019000,09830009000,30009000,100082890,50009000,098500019000,098100082890,9850009000,9830009017,98500019000,98100082890,985000114,5000114,10009000,02182890,+982182890,+9850009000,+9810009000'),
  BankSeed('پست بانک', 'bank_postbank', 'پست بانک', 'postbank.ir', '09850004940'),
  BankSeed('رفاه', 'bank_refah', 'رفاه', 'rb24.ir', 'Refah Bank'),
  BankSeed('رسالت', 'bank_resalat', 'رسالت', 'rqbank.ir', 'ResalatBank,0999994747,09999944444,ResalatBank'),
  BankSeed('صادرات', 'bank_saderat', 'صادرات', 'bsi.ir', 'BankSaderat,09830009419,099902318'),
  BankSeed('سامان', 'bank_saman', 'سامان', 'sb24.ir', '09999920000,09999984080,Bank Saman'),
  BankSeed('صنعت و معدن', 'bank_sanatomadan', 'صنعت و معدن,صنعت ومعدن', 'bim.ir', ''),
  BankSeed('سرمایه', 'bank_sarmaye', 'سرمایه', 'sbank.ir', ''),
  BankSeed('سپه', 'bank_sepah', 'سپه', 'banksepah.ir', 'BANK SEPAH'),
  BankSeed('شهر', 'bank_shahr', 'شهر', 'shahr-bank.ir', ''),
  BankSeed('سینا', 'bank_sina', 'سینا', 'sinabank.ir', 'Sina Bank'),
  BankSeed('تجارت', 'bank_tejarat', 'تجارت,BANK TEJARAT,Bank Tejarat', 'tejaratbank.ir', 'تجارت,BANK TEJARAT,Bank Tejarat'),
  BankSeed('توسعه', 'bank_tosee', 'توسعه', 'edbi.ir', ''),
  BankSeed('توسعه تعاون', 'bank_tosetaavan', 'توسعه تعاون', 'ttbank.ir', '09999900157,TOSE E BANK,TTBANK'),
  BankSeed('متفرقه', 'bank_z', 'متفرقه', 'bank_z', ''),
];
