FactoryBot.define do
  factory :user do
    pfm_user do
      build(:pfm_user)
    end
  end
end
