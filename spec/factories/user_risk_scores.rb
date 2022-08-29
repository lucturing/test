FactoryBot.define do
  factory :user_risk_score do
    user_id { 1 }
    phone_number_score { 1 }
    id_analytics_score { 1 }
    socure_30_score { 1 }
    reason_code_score { 1 }
    sardine_user_score { 1 }
    dispute_count { 1 }
    account_age_level { "MyString" }
    total { 1 }
    raw { "" }
  end
end
