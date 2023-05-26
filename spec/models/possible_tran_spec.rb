# == Schema Information
#
# Table name: possible_trans
#
#  id                 :bigint           not null, primary key
#  amount_in_cents    :integer          not null
#  description        :string
#  display_date       :date             not null
#  expire_on          :date
#  expired_at         :datetime
#  idempotency_key    :string
#  name               :string           not null
#  occurred_at        :date             not null
#  zeta_ownership     :boolean          default(FALSE)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  bill_payment_id    :integer
#  category_id        :integer
#  check_deposit_id   :integer
#  owner_id           :integer
#  prediction_item_id :integer          not null
#  subaccount_id      :integer
#  transfer_id        :integer
#
# Indexes
#
#  index_possible_trans_on_account_id                (account_id)
#  index_possible_trans_on_bill_payment_id           (bill_payment_id)
#  index_possible_trans_on_category_id               (category_id)
#  index_possible_trans_on_check_deposit_id          (check_deposit_id)
#  index_possible_trans_on_display_date              (display_date)
#  index_possible_trans_on_expire_on_and_expired_at  (expire_on,expired_at)
#  index_possible_trans_on_expired_at                (expired_at)
#  index_possible_trans_on_idempotency_key           (idempotency_key) UNIQUE
#  index_possible_trans_on_occurred_at               (occurred_at)
#  index_possible_trans_on_prediction_item_id        (prediction_item_id)
#  index_possible_trans_on_subaccount_id             (subaccount_id)
#  index_possible_trans_on_transfer_id               (transfer_id)
#
require 'rails_helper'

RSpec.describe PossibleTran, type: :model do
  subject { build(:possible_tran) }
  let(:account) { subject.account }

  describe '#instrument_upsert' do
    it 'is called on create' do
      expect(subject).to receive(:instrument_upsert)
      subject.save!
    end

    it 'is called on non-creation saves' do
      expect(subject).to receive(:instrument_upsert)
      subject.save!
      expect(subject).to receive(:instrument_upsert)
      subject.update!(expired_at: Time.now.utc)
    end

    it 'instruments an event for each user in the conversation' do
      expect(subject.account).to receive(:user_ids)
        .at_least(1)
        .times
        .and_return([subject.account.user_ids.first])
      message_recipient = double(:message_recipient, do_stuff_with: nil)
      subscriber =
        Notifications::Event.subscribe(
          Notifications::Event::POSSIBLE_TRAN_MODIFIED
        ) { |payload| message_recipient.do_stuff_with(payload) }
      subject.save!
      expect(message_recipient).to have_received(:do_stuff_with)
        .with(
          OpenStruct.new(
            id: subject.id,
            user_id: subject.account.user_ids.first,
            account_id: subject.account_id
          )
        )
        .once
      Notifications::Event.unsubscribe(subscriber)
    end
  end
end
