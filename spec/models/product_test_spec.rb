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
  pending "add some examples to (or delete) #{__FILE__}"
end
