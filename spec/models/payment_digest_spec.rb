# == Schema Information
#
# Table name: payment_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  process_date :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_payment_digests_on_process_date_and_user_id  (process_date,user_id) UNIQUE
#  index_payment_digests_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe PaymentDigest, type: :model do
  it { should belong_to(:user) }
  it { should have_many(:payment_digest_objects) }
  it { should have_many(:bill_payments) }
  it { should have_many(:transfers) }

  subject { create :payment_digest }

  describe '#payments' do
    let(:user) { create :user, :with_account }

    let!(:transfer1) do
      create :transfer,
             :wire,
             payment_digests: [subject],
             amount_in_cents: 55_000,
             account: user.main_account,
             to: create(:counterparty, name: 'Mom', creator: user),
             from: user.main_account,
             creator: user,
             context: PaySomeone::Query::CONTEXT
    end

    let!(:transfer2) do
      create :transfer,
             :ach_credit,
             payment_digests: [subject],
             amount_in_cents: 55_000,
             account: user.main_account,
             to: create(:counterparty, name: 'Mom', creator: user),
             from: user.main_account,
             creator: user,
             context: PaySomeone::Query::CONTEXT
    end

    it 'returns a set of uniform objects' do
      expect(subject.payments.map(&:to_h)).to contain_exactly(
        Payment.new(payment: transfer1).to_h,
        Payment.new(payment: transfer2).to_h
      )
    end
  end
end
