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
               bill_counterparty:
                 create(
                   :bill_counterparty,
                   name: 'Bob Bobberson',
                   creator: user,
                   account: user.main_account
                 )
      end

      # let!(:transfer) do
      #   create :bill_payment,
      #          payment_digests: [subject],
      #          account: user.main_account,
      #          creator: user
      # end
      it 'returns a set of uniform objects' do
        expect(subject.payments).to eq(
          [
            described_class::Payment.new(
              10_000,
              'Bob Bobberson',
              user.main_account.nickname,
              'Check',
              nil,
              nil,
              nil
            )
          ]
        )
      end
    end
  end
end
