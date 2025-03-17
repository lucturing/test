# == Schema Information
#
# Table name: trans
#
#  id                             :bigint           not null, primary key
#  account_balance_in_cents       :bigint
#  amount_in_cents                :bigint           not null
#  archived_at                    :datetime
#  archived_reason                :string
#  bank_timestamp                 :datetime
#  chargeback_type                :string
#  check_number                   :string
#  clearance_processed_at         :datetime
#  code                           :string           default("other")
#  description                    :string
#  direct_deposit                 :boolean          default(FALSE), not null
#  display_date                   :date
#  envelope_amount_in_cents       :integer          default(0), not null
#  extended_timestamp             :string
#  fee                            :boolean          default(FALSE), not null
#  fingerprint                    :string
#  has_notes                      :boolean          default(FALSE), not null
#  hold_released_at               :datetime
#  interest                       :boolean          default(FALSE), not null
#  merchant_hold_expires_at       :datetime
#  merchant_location              :string
#  name                           :string           not null
#  name_is_stable                 :boolean          default(FALSE)
#  network_recurring_flagged      :boolean          default(FALSE), not null
#  occurred_at                    :datetime
#  original_category              :string           default("other expense"), not null
#  original_description           :string
#  original_name                  :string
#  owner_type                     :string
#  pending                        :boolean          default(FALSE)
#  processed_data_at              :datetime
#  processed_name                 :string
#  processed_notifications_at     :datetime
#  recurring_transfer_frequency   :string
#  refund                         :boolean          default(FALSE), not null
#  related_transfer_ids           :text             default([]), not null, is an Array
#  release_hold_on                :date
#  scheduled_settlement_at        :datetime
#  status_timeline                :jsonb            not null
#  tp_type                        :string           default("purchase"), not null
#  type_source                    :string
#  wire                           :string
#  zeta_ownership                 :boolean          default(FALSE), not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  account_id                     :integer          not null
#  bill_payment_id                :integer
#  bureau_vendor_id               :integer
#  card_event_id                  :integer
#  card_id                        :bigint
#  category_editor_id             :integer
#  category_id                    :integer
#  check_deposit_id               :integer
#  external_trace_id              :string
#  incoming_ach_datum_id          :integer
#  name_editor_id                 :integer
#  owner_id                       :bigint
#  parent_id                      :integer
#  recurring_item_stream_id       :integer
#  related_automation_instance_id :integer
#  spend_from_editor_id           :integer
#  subaccount_id                  :integer
#  tp_ach_id                      :string
#  tp_billpay_payment_id          :string
#  tp_book_id                     :string
#  tp_card_id                     :string
#  tp_check_id                    :string
#  tp_id                          :string
#  tp_issued_check_id             :string
#  tp_wire_id                     :string
#  transfer_id                    :integer
#  vendor_matcher_id              :integer
#
# Indexes
#
#  index_trans_on_account_id                   (account_id)
#  index_trans_on_archived_at                  (archived_at)
#  index_trans_on_bank_timestamp               (bank_timestamp)
#  index_trans_on_bill_payment_id              (bill_payment_id)
#  index_trans_on_card_id                      (card_id)
#  index_trans_on_category_id                  (category_id)
#  index_trans_on_check_deposit_id             (check_deposit_id)
#  index_trans_on_code                         (code)
#  index_trans_on_direct_deposit               (direct_deposit)
#  index_trans_on_display_date                 (display_date)
#  index_trans_on_display_date_and_created_at  (display_date,created_at)
#  index_trans_on_external_trace_id            (external_trace_id) UNIQUE
#  index_trans_on_has_notes                    (has_notes)
#  index_trans_on_incoming_ach_datum_id        (incoming_ach_datum_id)
#  index_trans_on_interest                     (interest)
#  index_trans_on_occurred_at                  (occurred_at)
#  index_trans_on_owner_id_and_owner_type      (owner_id,owner_type)
#  index_trans_on_parent_id                    (parent_id)
#  index_trans_on_pending                      (pending)
#  index_trans_on_processed_data_at            (processed_data_at)
#  index_trans_on_processed_notifications_at   (processed_notifications_at)
#  index_trans_on_recurring_item_stream_id     (recurring_item_stream_id)
#  index_trans_on_release_hold_on              (release_hold_on)
#  index_trans_on_scheduled_settlement_at      (scheduled_settlement_at)
#  index_trans_on_subaccount_id                (subaccount_id)
#  index_trans_on_tp_book_id                   (tp_book_id)
#  index_trans_on_tp_id                        (tp_id) UNIQUE
#  index_trans_on_tp_type                      (tp_type)
#  index_trans_on_transfer_id                  (transfer_id)
#  index_trans_on_type_source                  (type_source)
#  index_trans_on_vendor_matcher_id            (vendor_matcher_id)
#

require 'rails_helper'

RSpec.describe Tran, type: :model do
  let(:account) { create(:account) }

  before do
    Relationship.create_couple(
      user: account.users.first,
      partner: account.users.last
    )
  end

  describe '#set_display_date' do
    subject { build(:tran, account:) }
    it 'is called on before_create' do
      expect(subject.display_date).to eq nil
      subject.save
      expect(subject.display_date).to_not eq nil
    end

    it 'uses the occurrence date if it equals today' do
      subject.occurred_at = Date.current
      subject.save
      expect(subject.display_date).to eq Date.current
    end

    it 'uses today if the occurrence date is tomorrow' do
      subject.occurred_at = 1.day.from_now.to_date
      subject.save
      expect(subject.display_date).to eq Date.current
    end

    it 'uses the occurence date if it was yesterday' do
      subject.occurred_at = 1.day.ago.to_date
      subject.save
      expect(subject.display_date).to eq 1.day.ago.to_date
    end

    it 'doesnt override the date if set' do
      subject.display_date = 10.years.ago.to_date
      subject.save
      expect(subject.display_date).to eq 10.years.ago.to_date
    end
  end

  describe '#update_tp_data' do
    it 'is called on create when interest changes to true' do
      tx = build(:tran, account:)
      expect(tx).to receive(:update_tp_data)
      tx.save
    end

    it 'is called when a save changes interest to true' do
      tx = create(:tran)
      expect(tx).to receive(:update_tp_data)
      tx.update(interest: true)
    end

    it 'enqueues a job if the tx is interest' do
      tx = create(:tran)
      expect(Transactions::TpUpdaterJob).to receive(:perform_later).with(
        id: tx.id
      )
      tx.update(interest: true)
    end
  end

  describe '#is_push_to_card?' do
    context 'for a push to card transaction' do
      subject { build(:tran, :push_to_card) }

      it 'returns true' do
        expect(subject.is_push_to_card?).to eq true
      end
    end

    context 'for a general positive card transaction' do
      subject { build(:tran, :posted_card) }

      it 'returns false' do
        expect(subject.is_push_to_card?).to eq false
      end
    end
  end

  describe '#ensure_refund_flag' do
    context 'for a qualifying transaction' do
      subject do
        build(
          :tran,
          :posted_card,
          amount_in_cents: 256_00,
          name: 'Arbys',
          description: 'ARBYS 123ABC456XYZ REFUND',
          refund: false
        )
      end

      it 'sets the refund flag to true' do
        expect { subject.save }.to change { subject.refund }
          .from(false)
          .to(true)
      end
    end

    context 'for a negative transaction' do
      subject do
        build(
          :tran,
          :posted_card,
          amount_in_cents: -256_00,
          name: 'Arbys',
          description: 'ARBYS 123ABC456XYZ REFUND',
          refund: false
        )
      end

      it 'does not set the refund flag to true' do
        expect { subject.save }.to_not(change { subject.refund })
      end
    end

    context 'for a non-card transaction' do
      subject do
        build(
          :tran,
          amount_in_cents: 256_00,
          name: 'Arbys',
          description: 'ARBYS 123ABC456XYZ REFUND',
          refund: false
        )
      end

      it 'does not set the refund flag to true' do
        expect { subject.save }.to_not(change { subject.refund })
      end
    end

    context 'for a "cash-out" transaction' do
      subject do
        [
          {
            name: 'Sqccash Out Refund',
            description: 'SQC*<Cash Out > 1 - REFUND'
          },
          {
            name: 'Zelbob Bobberson Pnc Refund',
            description: 'ZEL*BOB BOBBERSON 000000000PNC001 - REFUND'
          }
        ].map do |attrs|
          build(
            :tran,
            :posted_card,
            amount_in_cents: 256_00,
            name: attrs[:name],
            description: attrs[:description],
            refund: false
          )
        end
      end

      it 'does not set the refund flag to true' do
        expect { subject.map(&:save) }.to_not(change { subject.map(&:refund) })
      end
    end
  end

  describe '#remove_rule' do
    let(:user) { account.users.first }
    let(:rule_1) do
      create :rule,
             account_ids: [account.id],
             rule_type: :category,
             creator: user
    end
    let(:rule_2) do
      create :rule,
             account_ids: [account.id],
             rule_type: :spend_from_goal,
             creator: user
    end

    subject { create(:tran, account:, rules: [rule_1, rule_2]) }

    it 'removes the rule from this transaction' do
      expect { subject.remove_rule(rule_1) }.to(
        change { subject.reload.rules }.from([rule_1, rule_2]).to([rule_2])
      )
    end

    it 'does not destroy the rule' do
      expect { subject.remove_rule(rule_1) }.to_not(
        change { rule_1.reload.persisted? }
      )
    end
  end
end
