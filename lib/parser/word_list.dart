/// A category such as Food (expense) or Salary (income).
class EntryCategory {
  final String name;
  final bool isIncome;

  const EntryCategory(this.name, {this.isIncome = false});

  @override
  bool operator ==(Object other) =>
      other is EntryCategory &&
      other.name == name &&
      other.isIncome == isIncome;

  @override
  int get hashCode => Object.hash(name, isIncome);

  @override
  String toString() => name;
}

/// Words the app knows on day one. Add your own words here.
/// Two-word phrases ("water bill") are checked before single words ("water").
const Map<String, List<String>> expenseWords = {
  'Food': [
    'food', 'breakfast', 'lunch', 'dinner', 'snacks', 'tea', 'coffee', 'cha',
    'nasta', 'khabar', 'bazar', 'bajar', 'grocery', 'biryani', 'burger',
    'pizza', 'singara', 'rice', 'chal', 'dim', 'egg', 'mach', 'murgi',
    'water', 'pani', 'iftar', 'fuchka', 'চা', 'কফি', 'নাস্তা', 'খাবার',
    'বাজার', 'লাঞ্চ', 'ডিনার', 'বিরিয়ানি', 'সিঙ্গারা', 'চাল', 'ডিম', 'মাছ',
    'মুরগি', 'পানি', 'ফুচকা',
  ],
  'Transport': [
    'rickshaw', 'riksha', 'rikshaw', 'bus', 'cng', 'uber', 'pathao', 'train',
    'metro', 'taxi', 'bike', 'petrol', 'রিকশা', 'রিক্সা', 'বাস', 'সিএনজি',
    'উবার', 'পাঠাও', 'ট্রেন', 'মেট্রো',
  ],
  'Mobile/Internet': [
    'recharge', 'flexiload', 'internet', 'wifi', 'data', 'mb', 'রিচার্জ',
    'ফ্লেক্সিলোড', 'ইন্টারনেট', 'ওয়াইফাই',
  ],
  'Bills': [
    'rent', 'current', 'electricity', 'gas', 'water bill', 'pani bill',
    'basa vara', 'bari vara', 'house rent', 'bill', 'বিদ্যুৎ', 'কারেন্ট',
    'গ্যাস', 'পানি বিল', 'বাসা ভাড়া', 'বাড়ি ভাড়া', 'বিল',
  ],
  'Shopping': [
    'shopping', 'shirt', 'tshirt', 'pant', 'shoes', 'juta', 'gift', 'daraz',
    'শপিং', 'শার্ট', 'প্যান্ট', 'জুতা', 'গিফট',
  ],
  'Health': [
    'medicine', 'doctor', 'oshudh', 'osud', 'hospital', 'pharmacy', 'gym',
    'ওষুধ', 'ঔষধ', 'ডাক্তার', 'হাসপাতাল',
  ],
  'Education': [
    'book', 'books', 'boi', 'khata', 'pen', 'photocopy', 'print', 'course',
    'বই', 'খাতা', 'কলম', 'ফটোকপি', 'প্রিন্ট',
  ],
};

/// These words make an entry income without needing a plus sign.
const Map<String, List<String>> incomeWords = {
  'Salary': ['salary', 'beton', 'bonus', 'বেতন', 'বোনাস'],
  'Freelance': ['freelance', 'freelancing', 'ফ্রিল্যান্স'],
};

/// These words pick an income type only when the entry is already income
/// ("+500 gift"), because on their own they could be an expense.
const Map<String, List<String>> incomeHintWords = {
  'Family': ['ma', 'baba', 'abbu', 'ammu', 'family', 'মা', 'বাবা', 'আব্বু', 'আম্মু'],
  'Gift': ['gift', 'eidi', 'salami', 'গিফট', 'ঈদি', 'সালামি'],
};
