FactoryBot.define do
  factory :admin_log do
    admin_id { 1 }
    browser { "MyString" }
    ip_address { "MyString" }
    controller { "MyString" }
    action { "MyString" }
    params { "" }
    note { "MyString" }
  end
end
