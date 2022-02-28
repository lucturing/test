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
require 'rails_helper'

RSpec.describe ProductTest, type: :model do
  subject { create :product_test }
  let(:user) { create :user }
  let!(:upcoming) { create :product_test, :upcoming }
  let!(:active) { create :product_test, :active }
  let!(:expired) { create :product_test, :expired }
  before do
    [upcoming, active, expired].each do |t|
      create :product_test_assignment, participant: user, product_test: t
    end
  end

  describe 'variant validation' do
    context 'multivariant' do
      let(:test) do
        build :product_test, assignment_method: 'multivariant', variants: ['a']
      end

      it 'is invalid for less than 2 variants' do
        expect(test.valid?).to be false
        expect(test.errors.full_messages).to eq [
             'Variants must have at least 2 unique values for multivariant rule'
           ]
        test.update!(variants: %w[a b c])
        expect(test.valid?).to be true
      end
    end

    context 'even_odd' do
      let(:test) do
        build :product_test, assignment_method: 'even_odd', variants: %w[a b c]
      end

      it 'is invalid for anything but 2 variants' do
        expect(test.valid?).to be false
        expect(test.errors.full_messages).to eq [
             'Variants must have exactly 2 unique values for even_odd rule'
           ]
        test.update!(variants: %w[a c])
        expect(test.valid?).to be true
      end
    end
  end
end
