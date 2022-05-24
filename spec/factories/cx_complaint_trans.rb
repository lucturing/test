FactoryBot.define do
  factory :cx_complaint_tran do
    transaction { create(:tran) }
  end
end
