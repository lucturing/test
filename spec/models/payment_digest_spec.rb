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

    context 'with both transfers and bill payments' do
      let!(:bill_payment) do
        create :bill_payment,
               amount_in_cents: 10_000,
               payment_digests: [subject],
               account: user.main_account,
               creator: user,
               context: PaySomeone::Query::BILL_CONTEXT,
               bill_counterparty:
                 create(
                   :bill_counterparty,
                   name: 'Bob Bobberson',
                   creator: user,
                   street_address_1: '123 Main St.',
                   account: user.main_account
                 )
      end

      let!(:transfer) do
        create :transfer,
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
          Payment.new(payment: bill_payment).to_h,
          Payment.new(payment: transfer).to_h
        )
      end
    end
  end
end
