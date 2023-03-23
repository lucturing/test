class PlaidCategory
  class << self
    def find_by_id(id)
      all[id.to_s]
    end

    def all
      {
        '10000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees',
          'bill_type' => 'Subscriptions'
        },
        '10001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Overdraft',
          'bill_type' => 'Other'
        },
        '10002000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, ATM',
          'bill_type' => 'Other'
        },
        '10003000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Late Payment',
          'bill_type' => 'Other'
        },
        '10004000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Fraud Dispute',
          'bill_type' => 'Other'
        },
        '10005000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Foreign Transaction',
          'bill_type' => 'Other'
        },
        '10006000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Wire Transfer',
          'bill_type' => 'Other'
        },
        '10007000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Insufficient Funds',
          'bill_type' => 'Other'
        },
        '10008000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Cash Advance',
          'bill_type' => 'Other'
        },
        '10009000' => {
          'grouping' => 'special',
          'hierarchy' => 'Bank Fees, Excess Activity',
          'bill_type' => 'Other'
        },
        '11000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Cash Advance',
          'bill_type' => 'Other'
        },
        '12000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community',
          'bill_type' => 'Subscriptions'
        },
        '12001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Animal Shelter',
          'bill_type' => 'Subscriptions'
        },
        '12002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Assisted Living Services',
          'bill_type' => 'Subscriptions'
        },
        '12002001' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Assisted Living Services, Facilities and Nursing Homes',
          'bill_type' => 'Subscriptions'
        },
        '12002002' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Assisted Living Services, Caretakers',
          'bill_type' => 'Subscriptions'
        },
        '12003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Cemetery',
          'bill_type' => 'Subscriptions'
        },
        '12004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Courts',
          'bill_type' => 'Subscriptions'
        },
        '12005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Day Care and Preschools',
          'bill_type' => 'Subscriptions'
        },
        '12006000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Disabled Persons Services',
          'bill_type' => 'Health'
        },
        '12007000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Drug and Alcohol Services',
          'bill_type' => 'Health'
        },
        '12008000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education',
          'bill_type' => 'Kids'
        },
        '12008001' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Vocational Schools',
          'bill_type' => 'Kids'
        },
        '12008002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Education, Tutoring and Educational Services',
          'bill_type' => 'Kids'
        },
        '12008003' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Primary and Secondary Schools',
          'bill_type' => 'Kids'
        },
        '12008004' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Fraternities and Sororities',
          'bill_type' => 'Kids'
        },
        '12008005' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Driving Schools',
          'bill_type' => 'Kids'
        },
        '12008006' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Dance Schools',
          'bill_type' => 'Kids'
        },
        '12008007' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Culinary Lessons and Schools',
          'bill_type' => 'Kids'
        },
        '12008008' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Computer Training',
          'bill_type' => 'Kids'
        },
        '12008009' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Colleges and Universities',
          'bill_type' => 'Kids'
        },
        '12008010' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Art School',
          'bill_type' => 'Kids'
        },
        '12008011' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Education, Adult Education',
          'bill_type' => 'Kids'
        },
        '12009000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Government Departments and Agencies',
          'bill_type' => 'Taxes'
        },
        '12010000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Government Lobbyists',
          'bill_type' => 'Not a bill'
        },
        '12011000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Housing Assistance and Shelters',
          'bill_type' => 'Rent'
        },
        '12012000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Law Enforcement',
          'bill_type' => 'Not a bill'
        },
        '12012001' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Law Enforcement, Police Stations',
          'bill_type' => 'Not a bill'
        },
        '12012002' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Law Enforcement, Fire Stations',
          'bill_type' => 'Not a bill'
        },
        '12012003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Law Enforcement, Correctional Institutions',
          'bill_type' => 'Not a bill'
        },
        '12013000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Libraries',
          'bill_type' => 'Subscriptions'
        },
        '12014000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Military',
          'bill_type' => 'Other'
        },
        '12015000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Organizations and Associations',
          'bill_type' => 'Subscriptions'
        },
        '12015001' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Organizations and Associations, Youth Organizations',
          'bill_type' => 'Subscriptions'
        },
        '12015002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Organizations and Associations, Environmental',
          'bill_type' => 'Subscriptions'
        },
        '12015003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Community, Organizations and Associations, Charities and Non-Profits',
          'bill_type' => 'Subscriptions'
        },
        '12016000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Post Offices',
          'bill_type' => 'Subscriptions'
        },
        '12017000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Public and Social Services',
          'bill_type' => 'Subscriptions'
        },
        '12018000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Religious',
          'bill_type' => 'Subscriptions'
        },
        '12018001' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Religious, Temple',
          'bill_type' => 'Subscriptions'
        },
        '12018002' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Religious, Synagogues',
          'bill_type' => 'Subscriptions'
        },
        '12018003' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Religious, Mosques',
          'bill_type' => 'Subscriptions'
        },
        '12018004' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Religious, Churches',
          'bill_type' => 'Subscriptions'
        },
        '12019000' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Senior Citizen Services',
          'bill_type' => 'Subscriptions'
        },
        '12019001' => {
          'grouping' => 'place',
          'hierarchy' => 'Community, Senior Citizen Services, Retirement',
          'bill_type' => 'Rent'
        },
        '13000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink',
          'bill_type' => 'Food'
        },
        '13001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Bar',
          'bill_type' => 'Food'
        },
        '13001001' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Bar, Wine Bar',
          'bill_type' => 'Food'
        },
        '13001002' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Bar, Sports Bar',
          'bill_type' => 'Food'
        },
        '13001003' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Bar, Hotel Lounge',
          'bill_type' => 'Food'
        },
        '13002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Breweries',
          'bill_type' => 'Food'
        },
        '13003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Internet Cafes',
          'bill_type' => 'Food'
        },
        '13004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife',
          'bill_type' => 'Food'
        },
        '13004001' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Strip Club',
          'bill_type' => 'Food'
        },
        '13004002' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Night Clubs',
          'bill_type' => 'Food'
        },
        '13004003' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Karaoke',
          'bill_type' => 'Food'
        },
        '13004004' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Jazz and Blues Cafe',
          'bill_type' => 'Food'
        },
        '13004005' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Hookah Lounges',
          'bill_type' => 'Food'
        },
        '13004006' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Nightlife, Adult Entertainment',
          'bill_type' => 'Food'
        },
        '13005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants',
          'bill_type' => 'Food'
        },
        '13005001' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Winery',
          'bill_type' => 'Food'
        },
        '13005002' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Vegan and Vegetarian',
          'bill_type' => 'Food'
        },
        '13005003' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Turkish',
          'bill_type' => 'Food'
        },
        '13005004' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Thai',
          'bill_type' => 'Food'
        },
        '13005005' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Swiss',
          'bill_type' => 'Food'
        },
        '13005006' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Sushi',
          'bill_type' => 'Food'
        },
        '13005007' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Steakhouses',
          'bill_type' => 'Food'
        },
        '13005008' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Spanish',
          'bill_type' => 'Food'
        },
        '13005009' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Seafood',
          'bill_type' => 'Food'
        },
        '13005010' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Scandinavian',
          'bill_type' => 'Food'
        },
        '13005011' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Portuguese',
          'bill_type' => 'Food'
        },
        '13005012' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Pizza',
          'bill_type' => 'Food'
        },
        '13005013' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Moroccan',
          'bill_type' => 'Food'
        },
        '13005014' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Middle Eastern',
          'bill_type' => 'Food'
        },
        '13005015' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Mexican',
          'bill_type' => 'Food'
        },
        '13005016' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Mediterranean',
          'bill_type' => 'Food'
        },
        '13005017' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Latin American',
          'bill_type' => 'Food'
        },
        '13005018' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Korean',
          'bill_type' => 'Food'
        },
        '13005019' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Juice Bar',
          'bill_type' => 'Food'
        },
        '13005020' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Japanese',
          'bill_type' => 'Food'
        },
        '13005021' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Italian',
          'bill_type' => 'Food'
        },
        '13005022' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Indonesian',
          'bill_type' => 'Food'
        },
        '13005023' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Indian',
          'bill_type' => 'Food'
        },
        '13005024' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Ice Cream',
          'bill_type' => 'Food'
        },
        '13005025' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Greek',
          'bill_type' => 'Food'
        },
        '13005026' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, German',
          'bill_type' => 'Food'
        },
        '13005027' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Gastropub',
          'bill_type' => 'Food'
        },
        '13005028' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, French',
          'bill_type' => 'Food'
        },
        '13005029' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Food Truck',
          'bill_type' => 'Food'
        },
        '13005030' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Fish and Chips',
          'bill_type' => 'Food'
        },
        '13005031' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Filipino',
          'bill_type' => 'Food'
        },
        '13005032' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Fast Food',
          'bill_type' => 'Food'
        },
        '13005033' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Falafel',
          'bill_type' => 'Food'
        },
        '13005034' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Ethiopian',
          'bill_type' => 'Food'
        },
        '13005035' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Eastern European',
          'bill_type' => 'Food'
        },
        '13005036' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Donuts',
          'bill_type' => 'Food'
        },
        '13005037' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Distillery',
          'bill_type' => 'Food'
        },
        '13005038' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Diners',
          'bill_type' => 'Food'
        },
        '13005039' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Dessert',
          'bill_type' => 'Food'
        },
        '13005040' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Delis',
          'bill_type' => 'Food'
        },
        '13005041' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Cupcake Shop',
          'bill_type' => 'Food'
        },
        '13005042' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Cuban',
          'bill_type' => 'Food'
        },
        '13005043' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Coffee Shop',
          'bill_type' => 'Food'
        },
        '13005044' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Chinese',
          'bill_type' => 'Food'
        },
        '13005045' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Caribbean',
          'bill_type' => 'Food'
        },
        '13005046' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Cajun',
          'bill_type' => 'Food'
        },
        '13005047' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Cafe',
          'bill_type' => 'Food'
        },
        '13005048' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Burrito',
          'bill_type' => 'Food'
        },
        '13005049' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Burgers',
          'bill_type' => 'Food'
        },
        '13005050' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Breakfast Spot',
          'bill_type' => 'Food'
        },
        '13005051' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Brazilian',
          'bill_type' => 'Food'
        },
        '13005052' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Barbecue',
          'bill_type' => 'Food'
        },
        '13005053' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Bakery',
          'bill_type' => 'Food'
        },
        '13005054' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Bagel Shop',
          'bill_type' => 'Food'
        },
        '13005055' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Australian',
          'bill_type' => 'Food'
        },
        '13005056' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Asian',
          'bill_type' => 'Food'
        },
        '13005057' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, American',
          'bill_type' => 'Food'
        },
        '13005058' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, African',
          'bill_type' => 'Food'
        },
        '13005059' => {
          'grouping' => 'place',
          'hierarchy' => 'Food and Drink, Restaurants, Afghan',
          'bill_type' => 'Food'
        },
        '14000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare',
          'bill_type' => 'Health'
        },
        '14001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services',
          'bill_type' => 'Health'
        },
        '14001001' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Psychologists',
          'bill_type' => 'Health'
        },
        '14001002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Pregnancy and Sexual Health',
          'bill_type' => 'Health'
        },
        '14001003' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Podiatrists',
          'bill_type' => 'Health'
        },
        '14001004' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Physical Therapy',
          'bill_type' => 'Health'
        },
        '14001005' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Optometrists',
          'bill_type' => 'Health'
        },
        '14001006' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Nutritionists',
          'bill_type' => 'Health'
        },
        '14001007' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Nurses',
          'bill_type' => 'Health'
        },
        '14001008' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Mental Health',
          'bill_type' => 'Health'
        },
        '14001009' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Medical Supplies and Labs',
          'bill_type' => 'Health'
        },
        '14001010' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Hospitals, Clinics and Medical Centers',
          'bill_type' => 'Health'
        },
        '14001011' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Emergency Services',
          'bill_type' => 'Health'
        },
        '14001012' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Dentists',
          'bill_type' => 'Health'
        },
        '14001013' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Counseling and Therapy',
          'bill_type' => 'Health'
        },
        '14001014' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Chiropractors',
          'bill_type' => 'Health'
        },
        '14001015' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Blood Banks and Centers',
          'bill_type' => 'Health'
        },
        '14001016' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Healthcare Services, Alternative Medicine',
          'bill_type' => 'Health'
        },
        '14001017' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Healthcare Services, Acupuncture',
          'bill_type' => 'Health'
        },
        '14002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians',
          'bill_type' => 'Health'
        },
        '14002001' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Urologists',
          'bill_type' => 'Health'
        },
        '14002002' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Respiratory',
          'bill_type' => 'Health'
        },
        '14002003' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Radiologists',
          'bill_type' => 'Health'
        },
        '14002004' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Psychiatrists',
          'bill_type' => 'Health'
        },
        '14002005' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Plastic Surgeons',
          'bill_type' => 'Health'
        },
        '14002006' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Pediatricians',
          'bill_type' => 'Health'
        },
        '14002007' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Pathologists',
          'bill_type' => 'Health'
        },
        '14002008' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Orthopedic Surgeons',
          'bill_type' => 'Health'
        },
        '14002009' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Ophthalmologists',
          'bill_type' => 'Health'
        },
        '14002010' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Oncologists',
          'bill_type' => 'Health'
        },
        '14002011' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Healthcare, Physicians, Obstetricians and Gynecologists',
          'bill_type' => 'Health'
        },
        '14002012' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Neurologists',
          'bill_type' => 'Health'
        },
        '14002013' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Internal Medicine',
          'bill_type' => 'Health'
        },
        '14002014' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, General Surgery',
          'bill_type' => 'Health'
        },
        '14002015' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Gastroenterologists',
          'bill_type' => 'Health'
        },
        '14002016' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Family Medicine',
          'bill_type' => 'Health'
        },
        '14002017' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Ear, Nose and Throat',
          'bill_type' => 'Health'
        },
        '14002018' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Dermatologists',
          'bill_type' => 'Health'
        },
        '14002019' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Cardiologists',
          'bill_type' => 'Health'
        },
        '14002020' => {
          'grouping' => 'place',
          'hierarchy' => 'Healthcare, Physicians, Anesthesiologists',
          'bill_type' => 'Health'
        },
        '15000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Interest',
          'bill_type' => 'Not a bill'
        },
        '15001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Interest, Interest Earned',
          'bill_type' => 'Not a bill'
        },
        '15002000' => {
          'grouping' => 'special',
          'hierarchy' => 'Interest, Interest Charged',
          'bill_type' => 'Not a bill'
        },
        '16000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Payment',
          'bill_type' => 'Other'
        },
        '16001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Payment, Credit Card',
          'bill_type' => 'Credit cards'
        },
        '16002000' => {
          'grouping' => 'special',
          'hierarchy' => 'Payment, Rent',
          'bill_type' => 'Rent'
        },
        '16003000' => {
          'grouping' => 'special',
          'hierarchy' => 'Payment, Loan',
          'bill_type' => 'Loans'
        },
        '17000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation',
          'bill_type' => 'Subscriptions'
        },
        '17001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment',
          'bill_type' => 'Subscriptions'
        },
        '17001001' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Theatrical Productions',
          'bill_type' => 'Subscriptions'
        },
        '17001002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Symphony and Opera',
          'bill_type' => 'Subscriptions'
        },
        '17001003' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Sports Venues',
          'bill_type' => 'Subscriptions'
        },
        '17001004' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Social Clubs',
          'bill_type' => 'Subscriptions'
        },
        '17001005' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Psychics and Astrologers',
          'bill_type' => 'Subscriptions'
        },
        '17001006' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Party Centers',
          'bill_type' => 'Subscriptions'
        },
        '17001007' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Music and Show Venues',
          'bill_type' => 'Subscriptions'
        },
        '17001008' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Museums',
          'bill_type' => 'Subscriptions'
        },
        '17001009' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Movie Theatres',
          'bill_type' => 'Subscriptions'
        },
        '17001010' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Fairgrounds and Rodeos',
          'bill_type' => 'Subscriptions'
        },
        '17001011' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Entertainment',
          'bill_type' => 'Subscriptions'
        },
        '17001012' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Dance Halls and Saloons',
          'bill_type' => 'Subscriptions'
        },
        '17001013' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Circuses and Carnivals',
          'bill_type' => 'Subscriptions'
        },
        '17001014' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Casinos and Gaming',
          'bill_type' => 'Subscriptions'
        },
        '17001015' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Bowling',
          'bill_type' => 'Subscriptions'
        },
        '17001016' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Billiards and Pool',
          'bill_type' => 'Subscriptions'
        },
        '17001017' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Art Dealers and Galleries',
          'bill_type' => 'Subscriptions'
        },
        '17001018' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Recreation, Arts and Entertainment, Arcades and Amusement Parks',
          'bill_type' => 'Subscriptions'
        },
        '17001019' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Arts and Entertainment, Aquarium',
          'bill_type' => 'Subscriptions'
        },
        '17002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Athletic Fields',
          'bill_type' => 'Subscriptions'
        },
        '17003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Baseball',
          'bill_type' => 'Subscriptions'
        },
        '17004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Basketball',
          'bill_type' => 'Subscriptions'
        },
        '17005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Batting Cages',
          'bill_type' => 'Subscriptions'
        },
        '17006000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Boating',
          'bill_type' => 'Subscriptions'
        },
        '17007000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Campgrounds and RV Parks',
          'bill_type' => 'Subscriptions'
        },
        '17008000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Canoes and Kayaks',
          'bill_type' => 'Subscriptions'
        },
        '17009000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Combat Sports',
          'bill_type' => 'Subscriptions'
        },
        '17010000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Cycling',
          'bill_type' => 'Subscriptions'
        },
        '17011000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Dance',
          'bill_type' => 'Subscriptions'
        },
        '17012000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Equestrian',
          'bill_type' => 'Subscriptions'
        },
        '17013000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Football',
          'bill_type' => 'Subscriptions'
        },
        '17014000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Go Carts',
          'bill_type' => 'Subscriptions'
        },
        '17015000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Golf',
          'bill_type' => 'Subscriptions'
        },
        '17016000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Gun Ranges',
          'bill_type' => 'Subscriptions'
        },
        '17017000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Gymnastics',
          'bill_type' => 'Subscriptions'
        },
        '17018000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Gyms and Fitness Centers',
          'bill_type' => 'Subscriptions'
        },
        '17019000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Hiking',
          'bill_type' => 'Subscriptions'
        },
        '17020000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Hockey',
          'bill_type' => 'Subscriptions'
        },
        '17021000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Hot Air Balloons',
          'bill_type' => 'Subscriptions'
        },
        '17022000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Hunting and Fishing',
          'bill_type' => 'Subscriptions'
        },
        '17023000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Landmarks',
          'bill_type' => 'Subscriptions'
        },
        '17023001' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Landmarks, Monuments and Memorials',
          'bill_type' => 'Subscriptions'
        },
        '17023002' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Landmarks, Historic Sites',
          'bill_type' => 'Subscriptions'
        },
        '17023003' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Landmarks, Gardens',
          'bill_type' => 'Subscriptions'
        },
        '17023004' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Landmarks, Buildings and Structures',
          'bill_type' => 'Subscriptions'
        },
        '17024000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Miniature Golf',
          'bill_type' => 'Subscriptions'
        },
        '17025000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors',
          'bill_type' => 'Subscriptions'
        },
        '17025001' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors, Rivers',
          'bill_type' => 'Subscriptions'
        },
        '17025002' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors, Mountains',
          'bill_type' => 'Subscriptions'
        },
        '17025003' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors, Lakes',
          'bill_type' => 'Subscriptions'
        },
        '17025004' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors, Forests',
          'bill_type' => 'Subscriptions'
        },
        '17025005' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Outdoors, Beaches',
          'bill_type' => 'Subscriptions'
        },
        '17026000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Paintball',
          'bill_type' => 'Subscriptions'
        },
        '17027000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Parks',
          'bill_type' => 'Subscriptions'
        },
        '17027001' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Parks, Playgrounds',
          'bill_type' => 'Subscriptions'
        },
        '17027002' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Parks, Picnic Areas',
          'bill_type' => 'Subscriptions'
        },
        '17027003' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Parks, Natural Parks',
          'bill_type' => 'Subscriptions'
        },
        '17028000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Personal Trainers',
          'bill_type' => 'Subscriptions'
        },
        '17029000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Race Tracks',
          'bill_type' => 'Subscriptions'
        },
        '17030000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Racquet Sports',
          'bill_type' => 'Subscriptions'
        },
        '17031000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Racquetball',
          'bill_type' => 'Subscriptions'
        },
        '17032000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Rafting',
          'bill_type' => 'Subscriptions'
        },
        '17033000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Recreation Centers',
          'bill_type' => 'Subscriptions'
        },
        '17034000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Rock Climbing',
          'bill_type' => 'Subscriptions'
        },
        '17035000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Running',
          'bill_type' => 'Subscriptions'
        },
        '17036000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Scuba Diving',
          'bill_type' => 'Subscriptions'
        },
        '17037000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Skating',
          'bill_type' => 'Subscriptions'
        },
        '17038000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Skydiving',
          'bill_type' => 'Subscriptions'
        },
        '17039000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Snow Sports',
          'bill_type' => 'Subscriptions'
        },
        '17040000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Soccer',
          'bill_type' => 'Subscriptions'
        },
        '17041000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Sports and Recreation Camps',
          'bill_type' => 'Subscriptions'
        },
        '17042000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Sports Clubs',
          'bill_type' => 'Subscriptions'
        },
        '17043000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Stadiums and Arenas',
          'bill_type' => 'Subscriptions'
        },
        '17044000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Swimming',
          'bill_type' => 'Subscriptions'
        },
        '17045000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Tennis',
          'bill_type' => 'Subscriptions'
        },
        '17046000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Water Sports',
          'bill_type' => 'Subscriptions'
        },
        '17047000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Yoga and Pilates',
          'bill_type' => 'Subscriptions'
        },
        '17048000' => {
          'grouping' => 'place',
          'hierarchy' => 'Recreation, Zoo',
          'bill_type' => 'Subscriptions'
        },
        '18000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service',
          'bill_type' => 'Other'
        },
        '18001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Advertising and Marketing',
          'bill_type' => 'Other'
        },
        '18001001' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Writing, Copywriting and Technical Writing',
          'bill_type' => 'Other'
        },
        '18001002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Search Engine Marketing and Optimization',
          'bill_type' => 'Other'
        },
        '18001003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Advertising and Marketing, Public Relations',
          'bill_type' => 'Other'
        },
        '18001004' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Promotional Items',
          'bill_type' => 'Other'
        },
        '18001005' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Print, TV, Radio and Outdoor Advertising',
          'bill_type' => 'Other'
        },
        '18001006' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Online Advertising',
          'bill_type' => 'Other'
        },
        '18001007' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Market Research and Consulting',
          'bill_type' => 'Other'
        },
        '18001008' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Direct Mail and Email Marketing Services',
          'bill_type' => 'Other'
        },
        '18001009' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Creative Services',
          'bill_type' => 'Other'
        },
        '18001010' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Advertising and Marketing, Advertising Agencies and Media Buyers',
          'bill_type' => 'Other'
        },
        '18003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Art Restoration',
          'bill_type' => 'Other'
        },
        '18004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Audiovisual',
          'bill_type' => 'Other'
        },
        '18005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automation and Control Systems',
          'bill_type' => 'Other'
        },
        '18006000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive',
          'bill_type' => 'Other'
        },
        '18006001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Towing',
          'bill_type' => 'Other'
        },
        '18006002' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Automotive, Motorcycle, Moped and Scooter Repair',
          'bill_type' => 'Other'
        },
        '18006003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Maintenance and Repair',
          'bill_type' => 'Other'
        },
        '18006004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Car Wash and Detail',
          'bill_type' => 'Other'
        },
        '18006005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Car Appraisers',
          'bill_type' => 'Other'
        },
        '18006006' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Auto Transmission',
          'bill_type' => 'Other'
        },
        '18006007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Auto Tires',
          'bill_type' => 'Other'
        },
        '18006008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Auto Smog Check',
          'bill_type' => 'Other'
        },
        '18006009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Automotive, Auto Oil and Lube',
          'bill_type' => 'Other'
        },
        '18007000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Business and Strategy Consulting',
          'bill_type' => 'Other'
        },
        '18008000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Business Services',
          'bill_type' => 'Other'
        },
        '18008001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Business Services, Printing and Publishing',
          'bill_type' => 'Other'
        },
        '18009000' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Cable',
          'bill_type' => 'Utilities'
        },
        '18010000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Chemicals and Gasses',
          'bill_type' => 'Utilities'
        },
        '18011000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Cleaning',
          'bill_type' => 'Other'
        },
        '18012000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Computers',
          'bill_type' => 'Subscriptions'
        },
        '18012001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Computers, Maintenance and Repair',
          'bill_type' => 'Loans'
        },
        '18012002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Computers, Software Development',
          'bill_type' => 'Not a bill'
        },
        '18013000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction',
          'bill_type' => 'Loans'
        },
        '18013001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Specialty',
          'bill_type' => 'Loans'
        },
        '18013002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Roofers',
          'bill_type' => 'Loans'
        },
        '18013003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Painting',
          'bill_type' => 'Loans'
        },
        '18013004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Masonry',
          'bill_type' => 'Loans'
        },
        '18013005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Infrastructure',
          'bill_type' => 'Loans'
        },
        '18013006' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Construction, Heating, Ventilating and Air Conditioning',
          'bill_type' => 'Loans'
        },
        '18013007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Electricians',
          'bill_type' => 'Loans'
        },
        '18013008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Contractors',
          'bill_type' => 'Loans'
        },
        '18013009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Carpet and Flooring',
          'bill_type' => 'Loans'
        },
        '18013010' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Construction, Carpenters',
          'bill_type' => 'Loans'
        },
        '18014000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Credit Counseling and Bankruptcy Services',
          'bill_type' => 'Loans'
        },
        '18015000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Dating and Escort',
          'bill_type' => 'Subscriptions'
        },
        '18016000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Employment Agencies',
          'bill_type' => 'Subscriptions'
        },
        '18017000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Engineering',
          'bill_type' => 'Subscriptions'
        },
        '18018000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Entertainment',
          'bill_type' => 'Utilities'
        },
        '18018001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Entertainment, Media',
          'bill_type' => 'Utilities'
        },
        '18019000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Events and Event Planning',
          'bill_type' => 'Other'
        },
        '18020000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial',
          'bill_type' => 'Loans'
        },
        '18020001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Taxes',
          'bill_type' => 'Taxes'
        },
        '18020002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Student Aid and Grants',
          'bill_type' => 'Loans'
        },
        '18020003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Stock Brokers',
          'bill_type' => 'Loans'
        },
        '18020004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Loans and Mortgages',
          'bill_type' => 'Mortgage'
        },
        '18020005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Holding and Investment Offices',
          'bill_type' => 'Loans'
        },
        '18020006' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Fund Raising',
          'bill_type' => 'Loans'
        },
        '18020007' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Financial, Financial Planning and Investments',
          'bill_type' => 'Loans'
        },
        '18020008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Credit Reporting',
          'bill_type' => 'Loans'
        },
        '18020009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Collections',
          'bill_type' => 'Loans'
        },
        '18020010' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Check Cashing',
          'bill_type' => 'Loans'
        },
        '18020011' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Business Brokers and Franchises',
          'bill_type' => 'Loans'
        },
        '18020012' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Banking and Finance',
          'bill_type' => 'Loans'
        },
        '18020013' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, ATMs',
          'bill_type' => 'Not a bill'
        },
        '18020014' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Financial, Accounting and Bookkeeping',
          'bill_type' => 'Subscriptions'
        },
        '18021000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Food and Beverage',
          'bill_type' => 'Food'
        },
        '18021001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Food and Beverage, Distribution',
          'bill_type' => 'Food'
        },
        '18021002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Food and Beverage, Catering',
          'bill_type' => 'Food'
        },
        '18022000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Funeral Services',
          'bill_type' => 'Other'
        },
        '18023000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Geological',
          'bill_type' => 'Other'
        },
        '18024000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement',
          'bill_type' => 'Loans'
        },
        '18024001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Upholstery',
          'bill_type' => 'Loans'
        },
        '18024002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Tree Service',
          'bill_type' => 'Loans'
        },
        '18024003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Home Improvement, Swimming Pool Maintenance and Services',
          'bill_type' => 'Loans'
        },
        '18024004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Storage',
          'bill_type' => 'Loans'
        },
        '18024005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Roofers',
          'bill_type' => 'Loans'
        },
        '18024006' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Pools and Spas',
          'bill_type' => 'Loans'
        },
        '18024007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Plumbing',
          'bill_type' => 'Loans'
        },
        '18024008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Pest Control',
          'bill_type' => 'Other'
        },
        '18024009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Painting',
          'bill_type' => 'Loans'
        },
        '18024010' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Movers',
          'bill_type' => 'Subscriptions'
        },
        '18024011' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Mobile Homes',
          'bill_type' => 'Rent'
        },
        '18024012' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Lighting Fixtures',
          'bill_type' => 'Other'
        },
        '18024013' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Landscaping and Gardeners',
          'bill_type' => 'Subscriptions'
        },
        '18024014' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Kitchens',
          'bill_type' => 'Loans'
        },
        '18024015' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Interior Design',
          'bill_type' => 'Loans'
        },
        '18024016' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Housewares',
          'bill_type' => 'Loans'
        },
        '18024017' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Home Inspection Services',
          'bill_type' => 'Loans'
        },
        '18024018' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Home Appliances',
          'bill_type' => 'Loans'
        },
        '18024019' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Home Improvement, Heating, Ventilation and Air Conditioning',
          'bill_type' => 'Loans'
        },
        '18024020' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Hardware and Services',
          'bill_type' => 'Loans'
        },
        '18024021' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Home Improvement, Fences, Fireplaces and Garage Doors',
          'bill_type' => 'Loans'
        },
        '18024022' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Electricians',
          'bill_type' => 'Loans'
        },
        '18024023' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Doors and Windows',
          'bill_type' => 'Loans'
        },
        '18024024' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Contractors',
          'bill_type' => 'Loans'
        },
        '18024025' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Carpet and Flooring',
          'bill_type' => 'Loans'
        },
        '18024026' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Carpenters',
          'bill_type' => 'Loans'
        },
        '18024027' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Home Improvement, Architects',
          'bill_type' => 'Loans'
        },
        '18025000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Household',
          'bill_type' => 'Loans'
        },
        '18026000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Human Resources',
          'bill_type' => 'Other'
        },
        '18027000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Immigration',
          'bill_type' => 'Other'
        },
        '18028000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Import and Export',
          'bill_type' => 'Other'
        },
        '18029000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Industrial Machinery and Vehicles',
          'bill_type' => 'Other'
        },
        '18030000' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Insurance',
          'bill_type' => 'Insurance'
        },
        '18031000' => {
          'grouping' => 'digital',
          'hierarchy' => 'Service, Internet Services',
          'bill_type' => 'Utilities'
        },
        '18032000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Leather',
          'bill_type' => 'Loans'
        },
        '18033000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Legal',
          'bill_type' => 'Loans'
        },
        '18034000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Logging and Sawmills',
          'bill_type' => 'Other'
        },
        '18035000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Machine Shops',
          'bill_type' => 'Other'
        },
        '18036000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Management',
          'bill_type' => 'Other'
        },
        '18037000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing',
          'bill_type' => 'Other'
        },
        '18037001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Apparel and Fabric Products',
          'bill_type' => 'Other'
        },
        '18037002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Chemicals and Gasses',
          'bill_type' => 'Other'
        },
        '18037003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Manufacturing, Computers and Office Machines',
          'bill_type' => 'Other'
        },
        '18037004' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Manufacturing, Electrical Equipment and Components',
          'bill_type' => 'Other'
        },
        '18037005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Food and Beverage',
          'bill_type' => 'Other'
        },
        '18037006' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Furniture and Fixtures',
          'bill_type' => 'Other'
        },
        '18037007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Glass Products',
          'bill_type' => 'Other'
        },
        '18037008' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Manufacturing, Industrial Machinery and Equipment',
          'bill_type' => 'Other'
        },
        '18037009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Leather Goods',
          'bill_type' => 'Other'
        },
        '18037010' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Metal Products',
          'bill_type' => 'Other'
        },
        '18037011' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Nonmetallic Mineral Products',
          'bill_type' => 'Other'
        },
        '18037012' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Paper Products',
          'bill_type' => 'Other'
        },
        '18037013' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Petroleum',
          'bill_type' => 'Other'
        },
        '18037014' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Plastic Products',
          'bill_type' => 'Other'
        },
        '18037015' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Rubber Products',
          'bill_type' => 'Other'
        },
        '18037016' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Service Instruments',
          'bill_type' => 'Other'
        },
        '18037017' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Textiles',
          'bill_type' => 'Other'
        },
        '18037018' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Tobacco',
          'bill_type' => 'Other'
        },
        '18037019' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Transportation Equipment',
          'bill_type' => 'Other'
        },
        '18037020' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Manufacturing, Wood Products',
          'bill_type' => 'Other'
        },
        '18038000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Media Production',
          'bill_type' => 'Utilities'
        },
        '18039000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Metals',
          'bill_type' => 'Other'
        },
        '18040000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Mining',
          'bill_type' => 'Other'
        },
        '18040001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Mining, Coal',
          'bill_type' => 'Other'
        },
        '18040002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Mining, Metal',
          'bill_type' => 'Other'
        },
        '18040003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Mining, Non-Metallic Minerals',
          'bill_type' => 'Other'
        },
        '18041000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, News Reporting',
          'bill_type' => 'Other'
        },
        '18042000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Oil and Gas',
          'bill_type' => 'Utilities'
        },
        '18043000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Packaging',
          'bill_type' => 'Other'
        },
        '18044000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Paper',
          'bill_type' => 'Other'
        },
        '18045000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care',
          'bill_type' => 'Health'
        },
        '18045001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Tattooing',
          'bill_type' => 'Other'
        },
        '18045002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Tanning Salons',
          'bill_type' => 'Health'
        },
        '18045003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Spas',
          'bill_type' => 'Health'
        },
        '18045004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Skin Care',
          'bill_type' => 'Health'
        },
        '18045005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Piercing',
          'bill_type' => 'Other'
        },
        '18045006' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Personal Care, Massage Clinics and Therapists',
          'bill_type' => 'Health'
        },
        '18045007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Manicures and Pedicures',
          'bill_type' => 'Health'
        },
        '18045008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Laundry and Garment Services',
          'bill_type' => 'Subscriptions'
        },
        '18045009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Hair Salons and Barbers',
          'bill_type' => 'Health'
        },
        '18045010' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Personal Care, Hair Removal',
          'bill_type' => 'Health'
        },
        '18046000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Petroleum',
          'bill_type' => 'Utilities'
        },
        '18047000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Photography',
          'bill_type' => 'Other'
        },
        '18048000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Plastics',
          'bill_type' => 'Other'
        },
        '18049000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Rail',
          'bill_type' => 'Other'
        },
        '18050000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate',
          'bill_type' => 'Mortgage'
        },
        '18050001' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Real Estate, Real Estate Development and Title Companies',
          'bill_type' => 'Mortgage'
        },
        '18050002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Real Estate Appraiser',
          'bill_type' => 'Mortgage'
        },
        '18050003' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Real Estate Agents',
          'bill_type' => 'Mortgage'
        },
        '18050004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Property Management',
          'bill_type' => 'Mortgage'
        },
        '18050005' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Corporate Housing',
          'bill_type' => 'Rent'
        },
        '18050006' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Commercial Real Estate',
          'bill_type' => 'Mortgage'
        },
        '18050007' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Building and Land Surveyors',
          'bill_type' => 'Mortgage'
        },
        '18050008' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Boarding Houses',
          'bill_type' => 'Rent'
        },
        '18050009' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Real Estate, Apartments, Condos and Houses',
          'bill_type' => 'Rent'
        },
        '18050010' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Real Estate, Rent',
          'bill_type' => 'Rent'
        },
        '18051000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Refrigeration and Ice',
          'bill_type' => 'Utilities'
        },
        '18052000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Renewable Energy',
          'bill_type' => 'Utilities'
        },
        '18053000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Repair Services',
          'bill_type' => 'Other'
        },
        '18054000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Research',
          'bill_type' => 'Other'
        },
        '18055000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Rubber',
          'bill_type' => 'Other'
        },
        '18056000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Scientific',
          'bill_type' => 'Other'
        },
        '18057000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Security and Safety',
          'bill_type' => 'Subscriptions'
        },
        '18058000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Shipping and Freight',
          'bill_type' => 'Other'
        },
        '18059000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Software Development',
          'bill_type' => 'Other'
        },
        '18060000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Storage',
          'bill_type' => 'Rent'
        },
        '18061000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Subscription',
          'bill_type' => 'Subscriptions'
        },
        '18062000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Tailors',
          'bill_type' => 'Subscriptions'
        },
        '18063000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Telecommunication Services',
          'bill_type' => 'Utilities'
        },
        '18064000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Textiles',
          'bill_type' => 'Other'
        },
        '18065000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Tourist Information and Services',
          'bill_type' => 'Other'
        },
        '18066000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Transportation',
          'bill_type' => 'Other'
        },
        '18067000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Travel Agents and Tour Operators',
          'bill_type' => 'Other'
        },
        '18068000' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Utilities',
          'bill_type' => 'Utilities'
        },
        '18068001' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Utilities, Water',
          'bill_type' => 'Utilities'
        },
        '18068002' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Utilities, Sanitary and Waste Management',
          'bill_type' => 'Utilities'
        },
        '18068003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Utilities, Heating, Ventilating, and Air Conditioning',
          'bill_type' => 'Utilities'
        },
        '18068004' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Utilities, Gas',
          'bill_type' => 'Utilities'
        },
        '18068005' => {
          'grouping' => 'special',
          'hierarchy' => 'Service, Utilities, Electric',
          'bill_type' => 'Utilities'
        },
        '18069000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Veterinarians',
          'bill_type' => 'Other'
        },
        '18070000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Water and Waste Management',
          'bill_type' => 'Utilities'
        },
        '18071000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Web Design and Development',
          'bill_type' => 'Other'
        },
        '18072000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Welding',
          'bill_type' => 'Other'
        },
        '18073000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Agriculture and Forestry',
          'bill_type' => 'Other'
        },
        '18073001' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Agriculture and Forestry, Crop Production',
          'bill_type' => 'Other'
        },
        '18073002' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Agriculture and Forestry, Forestry',
          'bill_type' => 'Other'
        },
        '18073003' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Service, Agriculture and Forestry, Livestock and Animals',
          'bill_type' => 'Other'
        },
        '18073004' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Agriculture and Forestry, Services',
          'bill_type' => 'Other'
        },
        '18074000' => {
          'grouping' => 'place',
          'hierarchy' => 'Service, Art and Graphic Design',
          'bill_type' => 'Other'
        },
        '19000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops',
          'bill_type' => 'Subscriptions'
        },
        '19001000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Adult',
          'bill_type' => 'Subscriptions'
        },
        '19002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Antiques',
          'bill_type' => 'Subscriptions'
        },
        '19003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Arts and Crafts',
          'bill_type' => 'Subscriptions'
        },
        '19004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Auctions',
          'bill_type' => 'Subscriptions'
        },
        '19005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive',
          'bill_type' => 'Subscriptions'
        },
        '19005001' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Used Car Dealers',
          'bill_type' => 'Subscriptions'
        },
        '19005002' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Salvage Yards',
          'bill_type' => 'Subscriptions'
        },
        '19005003' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, RVs and Motor Homes',
          'bill_type' => 'Subscriptions'
        },
        '19005004' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Motorcycles, Mopeds and Scooters',
          'bill_type' => 'Subscriptions'
        },
        '19005005' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Classic and Antique Car',
          'bill_type' => 'Subscriptions'
        },
        '19005006' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Car Parts and Accessories',
          'bill_type' => 'Subscriptions'
        },
        '19005007' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Automotive, Car Dealers and Leasing',
          'bill_type' => 'Subscriptions'
        },
        '19006000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Beauty Products',
          'bill_type' => 'Health'
        },
        '19007000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Bicycles',
          'bill_type' => 'Other'
        },
        '19008000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Boat Dealers',
          'bill_type' => 'Other'
        },
        '19009000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Bookstores',
          'bill_type' => 'Other'
        },
        '19010000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Cards and Stationery',
          'bill_type' => 'Other'
        },
        '19011000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Children',
          'bill_type' => 'Other'
        },
        '19012000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories',
          'bill_type' => 'Subscriptions'
        },
        '19012001' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Clothing and Accessories, Women's Store",
          'bill_type' => 'Subscriptions'
        },
        '19012002' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories, Swimwear',
          'bill_type' => 'Subscriptions'
        },
        '19012003' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories, Shoe Store',
          'bill_type' => 'Subscriptions'
        },
        '19012004' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Clothing and Accessories, Men's Store",
          'bill_type' => 'Subscriptions'
        },
        '19012005' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories, Lingerie Store',
          'bill_type' => 'Subscriptions'
        },
        '19012006' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Clothing and Accessories, Kids' Store",
          'bill_type' => 'Subscriptions'
        },
        '19012007' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories, Boutique',
          'bill_type' => 'Subscriptions'
        },
        '19012008' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Clothing and Accessories, Accessories Store',
          'bill_type' => 'Subscriptions'
        },
        '19013000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Computers and Electronics',
          'bill_type' => 'Subscriptions'
        },
        '19013001' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Computers and Electronics, Video Games',
          'bill_type' => 'Subscriptions'
        },
        '19013002' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Computers and Electronics, Mobile Phones',
          'bill_type' => 'Subscriptions'
        },
        '19013003' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Computers and Electronics, Cameras',
          'bill_type' => 'Subscriptions'
        },
        '19014000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Construction Supplies',
          'bill_type' => 'Subscriptions'
        },
        '19015000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Convenience Stores',
          'bill_type' => 'Subscriptions'
        },
        '19016000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Costumes',
          'bill_type' => 'Subscriptions'
        },
        '19017000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Dance and Music',
          'bill_type' => 'Subscriptions'
        },
        '19018000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Department Stores',
          'bill_type' => 'Subscriptions'
        },
        '19019000' => {
          'grouping' => 'digital',
          'hierarchy' => 'Shops, Digital Purchase',
          'bill_type' => 'Subscriptions'
        },
        '19020000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Discount Stores',
          'bill_type' => 'Subscriptions'
        },
        '19021000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Electrical Equipment',
          'bill_type' => 'Subscriptions'
        },
        '19022000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Equipment Rental',
          'bill_type' => 'Subscriptions'
        },
        '19023000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Flea Markets',
          'bill_type' => 'Subscriptions'
        },
        '19024000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Florists',
          'bill_type' => 'Subscriptions'
        },
        '19025000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Food and Beverage Store',
          'bill_type' => 'Subscriptions'
        },
        '19025001' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Food and Beverage Store, Specialty',
          'bill_type' => 'Subscriptions'
        },
        '19025002' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Food and Beverage Store, Health Food',
          'bill_type' => 'Subscriptions'
        },
        '19025003' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Food and Beverage Store, Farmers Markets',
          'bill_type' => 'Subscriptions'
        },
        '19025004' => {
          'grouping' => 'place',
          'hierarchy' =>
            'Shops, Food and Beverage Store, Beer, Wine and Spirits',
          'bill_type' => 'Subscriptions'
        },
        '19026000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Fuel Dealer',
          'bill_type' => 'Subscriptions'
        },
        '19027000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Furniture and Home Decor',
          'bill_type' => 'Subscriptions'
        },
        '19028000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Gift and Novelty',
          'bill_type' => 'Subscriptions'
        },
        '19029000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Glasses and Optometrist',
          'bill_type' => 'Subscriptions'
        },
        '19030000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Hardware Store',
          'bill_type' => 'Subscriptions'
        },
        '19031000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Hobby and Collectibles',
          'bill_type' => 'Subscriptions'
        },
        '19032000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Industrial Supplies',
          'bill_type' => 'Subscriptions'
        },
        '19033000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Jewelry and Watches',
          'bill_type' => 'Subscriptions'
        },
        '19034000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Luggage',
          'bill_type' => 'Subscriptions'
        },
        '19035000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Marine Supplies',
          'bill_type' => 'Subscriptions'
        },
        '19036000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Music, Video and DVD',
          'bill_type' => 'Subscriptions'
        },
        '19037000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Musical Instruments',
          'bill_type' => 'Subscriptions'
        },
        '19038000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Newsstands',
          'bill_type' => 'Subscriptions'
        },
        '19039000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Office Supplies',
          'bill_type' => 'Subscriptions'
        },
        '19040000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet',
          'bill_type' => 'Subscriptions'
        },
        '19040001' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Outlet, Women's Store",
          'bill_type' => 'Subscriptions'
        },
        '19040002' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet, Swimwear',
          'bill_type' => 'Subscriptions'
        },
        '19040003' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet, Shoe Store',
          'bill_type' => 'Subscriptions'
        },
        '19040004' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Outlet, Men's Store",
          'bill_type' => 'Subscriptions'
        },
        '19040005' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet, Lingerie Store',
          'bill_type' => 'Subscriptions'
        },
        '19040006' => {
          'grouping' => 'place',
          'hierarchy' => "Shops, Outlet, Kids' Store",
          'bill_type' => 'Subscriptions'
        },
        '19040007' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet, Boutique',
          'bill_type' => 'Subscriptions'
        },
        '19040008' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Outlet, Accessories Store',
          'bill_type' => 'Subscriptions'
        },
        '19041000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Pawn Shops',
          'bill_type' => 'Subscriptions'
        },
        '19042000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Pets',
          'bill_type' => 'Subscriptions'
        },
        '19043000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Pharmacies',
          'bill_type' => 'Subscriptions'
        },
        '19044000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Photos and Frames',
          'bill_type' => 'Subscriptions'
        },
        '19045000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Shopping Centers and Malls',
          'bill_type' => 'Subscriptions'
        },
        '19046000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Sporting Goods',
          'bill_type' => 'Subscriptions'
        },
        '19047000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Supermarkets and Groceries',
          'bill_type' => 'Subscriptions'
        },
        '19048000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Tobacco',
          'bill_type' => 'Subscriptions'
        },
        '19049000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Toys',
          'bill_type' => 'Subscriptions'
        },
        '19050000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Vintage and Thrift',
          'bill_type' => 'Subscriptions'
        },
        '19051000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Warehouses and Wholesale Stores',
          'bill_type' => 'Subscriptions'
        },
        '19052000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Wedding and Bridal',
          'bill_type' => 'Subscriptions'
        },
        '19053000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Wholesale',
          'bill_type' => 'Subscriptions'
        },
        '19054000' => {
          'grouping' => 'place',
          'hierarchy' => 'Shops, Lawn and Garden',
          'bill_type' => 'Subscriptions'
        },
        '20000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Tax',
          'bill_type' => 'Taxes'
        },
        '20001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Tax, Refund',
          'bill_type' => 'Other'
        },
        '20002000' => {
          'grouping' => 'special',
          'hierarchy' => 'Tax, Payment',
          'bill_type' => 'Taxes'
        },
        '21000000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer',
          'bill_type' => 'Other'
        },
        '21001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Internal Account Transfer',
          'bill_type' => 'Other'
        },
        '21002000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, ACH',
          'bill_type' => 'Other'
        },
        '21003000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Billpay',
          'bill_type' => 'Other'
        },
        '21004000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Check',
          'bill_type' => 'Other'
        },
        '21005000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Credit',
          'bill_type' => 'Not a bill'
        },
        '21006000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Debit',
          'bill_type' => 'Other'
        },
        '21007000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Deposit',
          'bill_type' => 'Not a bill'
        },
        '21007001' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Deposit, Check',
          'bill_type' => 'Not a bill'
        },
        '21007002' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Deposit, ATM',
          'bill_type' => 'Not a bill'
        },
        '21008000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Keep the Change Savings Program',
          'bill_type' => 'Not a bill'
        },
        '21009000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Payroll',
          'bill_type' => 'Not a bill'
        },
        '21009001' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Payroll, Benefits',
          'bill_type' => 'Not a bill'
        },
        '21010000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party',
          'bill_type' => 'Other'
        },
        '21010001' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Venmo',
          'bill_type' => 'Other'
        },
        '21010002' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Square Cash',
          'bill_type' => 'Other'
        },
        '21010003' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Square',
          'bill_type' => 'Other'
        },
        '21010004' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, PayPal',
          'bill_type' => 'Other'
        },
        '21010005' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Dwolla',
          'bill_type' => 'Other'
        },
        '21010006' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Coinbase',
          'bill_type' => 'Other'
        },
        '21010007' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Chase QuickPay',
          'bill_type' => 'Other'
        },
        '21010008' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Acorns',
          'bill_type' => 'Other'
        },
        '21010009' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Digit',
          'bill_type' => 'Other'
        },
        '21010010' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Betterment',
          'bill_type' => 'Other'
        },
        '21010011' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Third Party, Plaid',
          'bill_type' => 'Other'
        },
        '21011000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Wire',
          'bill_type' => 'Other'
        },
        '21012000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Withdrawal',
          'bill_type' => 'Other'
        },
        '21012001' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Withdrawal, Check',
          'bill_type' => 'Other'
        },
        '21012002' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Withdrawal, ATM',
          'bill_type' => 'Other'
        },
        '21013000' => {
          'grouping' => 'special',
          'hierarchy' => 'Transfer, Save As You Go',
          'bill_type' => 'Other'
        },
        '22000000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel',
          'bill_type' => 'Other'
        },
        '22001000' => {
          'grouping' => 'special',
          'hierarchy' => 'Travel, Airlines and Aviation Services',
          'bill_type' => 'Other'
        },
        '22002000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Airports',
          'bill_type' => 'Other'
        },
        '22003000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Boat',
          'bill_type' => 'Other'
        },
        '22004000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Bus Stations',
          'bill_type' => 'Other'
        },
        '22005000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Car and Truck Rentals',
          'bill_type' => 'Other'
        },
        '22006000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Car Service',
          'bill_type' => 'Other'
        },
        '22006001' => {
          'grouping' => 'special',
          'hierarchy' => 'Travel, Car Service, Ride Share',
          'bill_type' => 'Other'
        },
        '22007000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Charter Buses',
          'bill_type' => 'Other'
        },
        '22008000' => {
          'grouping' => 'special',
          'hierarchy' => 'Travel, Cruises',
          'bill_type' => 'Other'
        },
        '22009000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Gas Stations',
          'bill_type' => 'Other'
        },
        '22010000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Heliports',
          'bill_type' => 'Other'
        },
        '22011000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Limos and Chauffeurs',
          'bill_type' => 'Other'
        },
        '22012000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging',
          'bill_type' => 'Other'
        },
        '22012001' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Resorts',
          'bill_type' => 'Other'
        },
        '22012002' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Lodges and Vacation Rentals',
          'bill_type' => 'Other'
        },
        '22012003' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Hotels and Motels',
          'bill_type' => 'Other'
        },
        '22012004' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Hostels',
          'bill_type' => 'Other'
        },
        '22012005' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Cottages and Cabins',
          'bill_type' => 'Other'
        },
        '22012006' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Lodging, Bed and Breakfasts',
          'bill_type' => 'Other'
        },
        '22013000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Parking',
          'bill_type' => 'Other'
        },
        '22014000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Public Transportation Services',
          'bill_type' => 'Other'
        },
        '22015000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Rail',
          'bill_type' => 'Other'
        },
        '22016000' => {
          'grouping' => 'special',
          'hierarchy' => 'Travel, Taxi',
          'bill_type' => 'Other'
        },
        '22017000' => {
          'grouping' => 'special',
          'hierarchy' => 'Travel, Tolls and Fees',
          'bill_type' => 'Other'
        },
        '22018000' => {
          'grouping' => 'place',
          'hierarchy' => 'Travel, Transportation Centers',
          'bill_type' => 'Other'
        }
      }
    end
  end
end
