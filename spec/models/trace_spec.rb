# == Schema Information
#
# Table name: traces
#
#  id                       :bigint           not null, primary key
#  atm_network_fee_in_cents :integer
#  atm_transaction          :boolean          default(FALSE), not null
#  card_present             :boolean          default(FALSE), not null
#  clearance_processed_at   :datetime
#  credit_processed_at      :datetime
#  decline                  :boolean          default(FALSE), not null
#  ecommerce                :boolean          default(FALSE)
#  eligible_fee_type        :string
#  fee_applies              :boolean          default(FALSE), not null
#  fee_processed_at         :datetime
#  force_skip_fees          :boolean          default(FALSE), not null
#  foreign_transaction      :boolean          default(FALSE), not null
#  fraud_risk_score         :integer
#  network                  :string
#  out_of_network_atm       :boolean          default(FALSE), not null
#  pin_present              :boolean          default(FALSE)
#  source_type              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint
#  source_id                :bigint
#  trace_id                 :string           not null
#
# Indexes
#
#  index_traces_on_account_id           (account_id)
#  index_traces_on_atm_transaction      (atm_transaction)
#  index_traces_on_card_present         (card_present)
#  index_traces_on_decline              (decline)
#  index_traces_on_fee_applies          (fee_applies)
#  index_traces_on_fee_processed_at     (fee_processed_at)
#  index_traces_on_foreign_transaction  (foreign_transaction)
#  index_traces_on_out_of_network_atm   (out_of_network_atm)
#  index_traces_on_source               (source_type,source_id)
#  index_traces_on_trace_id             (trace_id) UNIQUE
#
require 'rails_helper'

RSpec.describe Trace, type: :model do
  let!(:system_account) { create :internal_account }
  before(:each) do
    trace.reload
  end
  describe '#update_from_sources' do
    context 'with a foreign transaction' do
      let(:trace) { create(:trace, :with_foreign_tx) }

      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          ecommerce: false,
          fee_applies: false,
          foreign_transaction: true,
          out_of_network_atm: false,
          pin_present: false,
          fraud_risk_score: nil
        )
      end
    end

    context 'with a card event that has a fraud risk score' do
      let(:trace) { create(:trace, :with_domestic_tx, fraud_risk_score: 77) }
      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          ecommerce: false,
          fee_applies: false,
          foreign_transaction: false,
          out_of_network_atm: false,
          fraud_risk_score: 77
        )
      end
    end

    context 'with an ecommerce transaction' do
      let(:trace) { create(:trace, :with_ecomm_tx) }
      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          ecommerce: true,
          fee_applies: false,
          foreign_transaction: false,
          out_of_network_atm: false,
          fraud_risk_score: nil
        )
      end
    end

    context 'with a domestic transaction' do
      let(:trace) { create(:trace, :with_domestic_tx) }

      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          ecommerce: false,
          fee_applies: false,
          foreign_transaction: false,
          out_of_network_atm: false,
          fraud_risk_score: nil
        )
      end
    end

    context 'a declined transaction' do
      let(:trace) { create(:trace, :with_domestic_tx, declined: true) }

      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: true,
          ecommerce: false,
          fee_applies: false,
          foreign_transaction: false,
          fraud_risk_score: nil
        )
      end
    end

    context 'an ATM transaction' do
      let(:trace) { create(:trace, :with_domestic_tx, atm_transaction: true) }

      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: true,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          ecommerce: false,
          fee_applies: true,
          foreign_transaction: false,
          out_of_network_atm: true,
          fraud_risk_score: nil,
          eligible_fee_type: Fee::OUT_OF_NETWORK_ATM_KEY
        )
      end

      context 'when account is VIP & first ATM tx of the month' do
        let!(:account) { create(:account, :vip) }
        let(:trace) do
          create(:trace, :with_domestic_tx, atm_transaction: true, account:)
        end

        it 'should not apply fees' do
          trace.update_from_sources
          expect(trace.fee_applies).to be false
        end

        it 'should refund the atm network fee up to $2.50' do
          trace.update_from_sources
          expect(trace.atm_network_fee_in_cents).to eq 100
          expect(trace.credit_processed_at).to be_present
          expect(InternalAdjustment.find_by(source: trace)).to have_attributes(
            amount_in_cents: 100,
            code: Fee::ATM_FEE_CREDIT_KEY
          )
        end

        context 'transaction has not yet appeared' do
          let(:trace) do
            create(:trace, :with_declined_card_event, atm_transaction: true,
                                                      account:)
          end

          it 'should not apply fees' do
            trace.update_from_sources
            expect(trace.fee_applies).to be false
          end

          it 'should not refund any atm network fee' do
            trace.update_from_sources
            expect(trace.atm_network_fee_in_cents).to eq 100
            expect(trace.credit_processed_at).to be nil
            expect(InternalAdjustment.find_by(source: trace)).to be nil
          end
        end
      end

      context 'when account is VIP & not the first ATM tx of the month' do
        let!(:account) { create(:account, :vip) }
        let!(:trace) do
          create(
            :trace,
            :with_domestic_tx,
            atm_transaction: true,
            account:
          ).reload
        end
        let!(:trace2) do
          create(
            :trace,
            :with_domestic_tx,
            atm_transaction: true,
            account:
          ).reload
        end
        let!(:trace3) do
          create(
            :trace,
            :with_domestic_tx,
            atm_transaction: true,
            account:
          ).reload
        end
        it 'should apply fees' do
          trace.update_from_sources
          trace2.update_from_sources

          expect([
                   trace.fee_applies,
                   trace2.fee_applies,
                   trace3.fee_applies
                 ]).to eq([false, true, true])
        end

        context 'when first trace is for a decline' do
          let!(:trace) do
            create(
              :trace,
              :with_declined_card_event,
              atm_transaction: true,
              account:
            ).reload
          end
          let!(:trace3) do
            create(
              :trace,
              :with_domestic_tx,
              atm_transaction: true,
              account:
            ).reload
          end

          it 'should not apply fees to the second trace' do
            trace.update_from_sources
            trace2.update_from_sources
            trace3.update_from_sources

            expect([
                     trace.fee_applies,
                     trace2.fee_applies,
                     trace3.fee_applies
                   ]).to eq([false, false, true])
          end
        end
      end
    end

    context 'a pin-present transaction' do
      let(:trace) { create(:trace, :with_domestic_tx, pin_present: true) }

      it 'should store the correct data' do
        trace.update_from_sources
        expect(trace).to have_attributes(
          atm_transaction: false,
          card_present: false,
          clearance_processed_at: nil,
          decline: false,
          fee_applies: false,
          foreign_transaction: false,
          pin_present: true,
          fraud_risk_score: nil
        )
      end
    end
  end

  describe '#chargeable?' do
    let(:trace) do
      create(:trace, :with_foreign_tx, cleared:, presented_card: true)
    end

    before { trace.reload }

    context 'with a foreign auth-request' do
      let(:cleared) { false }

      it 'should be false' do
        expect(trace.chargeable?).to be false
      end
    end

    context 'with a foreign auth-capture' do
      let(:cleared) { true }

      it 'should be true' do
        expect(trace.chargeable?).to be true
      end

      it 'should be false if the trace is force skipped' do
        expect(trace.chargeable?).to be true
        trace.update(force_skip_fees: true)
        expect(trace.chargeable?).to be false
      end
    end

    context 'with a domestic auth-capture' do
      let(:trace) do
        create(:trace, :with_domestic_tx, cleared: true, presented_card: true)
      end

      it 'should be false' do
        expect(trace.chargeable?).to be false
      end
    end

    context 'with a positive transaction related to an Astra deposit' do
      let(:trace) do
        create(:trace, tran: tx)
      end
      let(:cleared) { true }
      let(:user) { create :user }
      let(:account) { create :account, owners: [user] }
      let(:ao) do
        account.account_ownerships.first.tap { |ao| ao.update(astra_id: '123') }
      end
      let(:cp) { create :counterparty, :astra, creator: user }
      let(:tx) do
        create(
          :tran,
          transfer:
            create(
              :transfer,
              account:,
              status: 'sent',
              to: account,
              from: cp,
              amount_in_cents: 1000
            )
        )
      end

      it 'should be true and assess fee' do
        t = create(:trace, tran: tx)
        t.update_from_sources
        # fee is charged on create, so let's undo it
        InternalAdjustment.destroy_all
        t.fee_processed_at = nil
        expect(t.chargeable?).to be true
        expect(t.should_assess_fee?).to be true
      end

      context 'fee has already been charged' do
        let(:system_account) { create :internal_account }
        let!(:fee) do
          create :internal_adjustment,
                 to: system_account,
                 from: account,
                 code: Fee::ASTRA_ACH_CREDIT_FEE_KEY,
                 source: tx.transfer
        end

        it 'should be false and "should_assess_fee" should be false' do
          expect(trace.chargeable?).to be false
          expect(trace.should_assess_fee?).to be false
        end
      end
    end
  end

  describe '#chargeable_foreign_transaction?' do
    let(:trace) do
      create(:trace, :with_foreign_tx, cleared:, presented_card: true)
    end

    before { trace.reload }

    context 'with a foreign auth-request' do
      let(:cleared) { false }

      it 'should be false' do
        expect(trace.chargeable_foreign_transaction?).to be false
      end
    end

    context 'with a foreign auth-capture' do
      let(:cleared) { true }

      it 'should be true' do
        expect(trace.chargeable_foreign_transaction?).to be true
      end
    end

    context 'with a domestic auth-capture' do
      let(:trace) do
        create(:trace, :with_domestic_tx, cleared: true, presented_card: true)
      end

      it 'should be false' do
        expect(trace.chargeable_foreign_transaction?).to be false
      end
    end
  end
end
