# == Schema Information
#
# Table name: product_tests
#
#  id                :bigint           not null, primary key
#  assignment_method :string
#  description       :string
#  ends_on           :date
#  name              :string
#  scope             :string           not null
#  starts_on         :date
#  variants          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_product_tests_on_name  (name) UNIQUE
#
FactoryBot.define do
  factory :product_test do
    scope { %i[user account].sample }
    variants { %w[a b] }
    name { Faker::Internet.slug(glue: '_') }
    description { Faker::Hipster.sentence }
    assignment_method { 'even_odd' }

    trait :upcoming do
      starts_on { 2.days.from_now }
    end

    trait :active do
      starts_on { 2.days.ago }
      ends_on { 1.week.from_now }
    end

    trait :expired do
      starts_on { 2.days.ago }
      ends_on { 1.day.ago }
    end
  end
end
