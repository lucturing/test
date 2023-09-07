require 'rails_helper'

RSpec.describe InternalAdjustments::ChargeCreator do
  let(:account) { create(:account) }
  let(:wire_cp) do
    create(:counterparty, creator: account.users.first, payment_method: 'wire')
  end
  let!(:internal_account) { create(:internal_account) }
  let(:source) do
    create(
      :transfer,
      from: account,
      to: wire_cp,
      amount_in_cents: 10_000,
      creator: account.users.first
    )
  end

  let(:subject) { described_class.new(source: source) }

  describe '::FEES' do
    it 'has the proper amount for wires' do
      expect(Fee::FEES[:wire_fee]).to eq 20_00
    end

    it 'has the proper amount for out of network atms' do
      expect(Fee::FEES[:out_of_network_atm_fee]).to eq 2_50
    end

    it 'has the proper amount for check issuance' do
      expect(Fee::FEES[:check_issue_fee]).to eq 3_00
    end
  end

  describe '#new' do
    it 'requires the source but not a creator' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
      expect(subject.creator).to eq Admin.system_account
      creator_override =
        described_class.new(source: source, creator: account.users.first)
      expect(creator_override.creator).to eq account.users.first
    end
  end

  describe '#process' do
    it 'doesnt create an adjustment and records an error if the internal account isnt configured' do
      InternalAccount.destroy_all
      expect { subject.process }.to_not change(InternalAdjustment, :count)
      expect(subject.errors).to eq [
           { field: 'to', error: 'Zeta operational account is not configured' }
         ]
    end

    it 'doesnt create an adjustment and records an error if the type isnt chargable' do
      wire_cp.update(payment_method: 'ach')
      expect { subject.process }.to_not change(InternalAdjustment, :count)
      expect(subject.errors).to eq [
           { field: 'amount_in_cents', error: 'Amount is invalid' }
         ]
    end

    it 'saves an adjustment with the expected attributes' do
      expect { subject.process }.to change(InternalAdjustment, :count).by(1)
      expect(subject.ia).to have_attributes(
        source: source,
        from: account,
        to: internal_account,
        amount_in_cents: 2000,
        creator: Admin.system_account,
        code: Fee::WIRE_KEY,
        idempotency_key: "wire_fee-Transfer-#{source.id}"
      )
    end
  end

  describe '#chargable_amount' do
    it 'returns the correct amount for a wire_fee' do
      allow(subject).to receive(:type_code).and_return Fee::WIRE_KEY
      expect(subject.chargable_amount).to eq 2000
    end

    it 'returns the correct amount for an out of network atm fee' do
      allow(subject).to receive(
        :type_code
      ).and_return Fee::OUT_OF_NETWORK_ATM_KEY
      expect(subject.chargable_amount).to eq 250
    end

    it 'returns the correct amount for a foreign out of network atm fee' do
      allow(subject).to receive(
        :type_code
      ).and_return Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
      expect(subject.chargable_amount).to eq 250
    end

    it 'returns the correct amount for a foreign transaction fee' do
      allow(subject).to receive(
        :type_code
      ).and_return Fee::FOREIGN_TRANSACTION_KEY

      # 2.75% of 100.00 is 2.75
      expect(subject.chargable_amount).to eq 275
    end

    it 'returns the correct amount for card replacement fee' do
      allow(subject).to receive(:type_code).and_return Fee::CARD_REPLACEMENT_KEY

      # 2.75% of 100.00 is 2.75
      expect(subject.chargable_amount).to eq 500
    end

    it 'returns the invoice amount if its for a subscription' do
      allow(subject).to receive(:source).and_return SubscriptionInvoice.new(
                                    amount_in_cents: 321
                                  )
      expect(subject.chargable_amount).to eq 321
    end

    it 'returns the correct amount for a check issue fee' do
      allow(subject).to receive(:type_code).and_return Fee::CHECK_ISSUE_KEY
      expect(subject.chargable_amount).to eq 300
    end
  end

  describe '#type_code' do
    it 'returns wire_fee when appropriate' do
      expect(subject.type_code).to eq 'wire_fee'
    end

    it 'returns check_issue_fee when appropriate' do
      charger =
        described_class.new(
          source: build(:transfer, :check, amount_in_cents: 100_00)
        )

      expect(charger.type_code).to eq 'check_issue_fee'
    end

    it 'returns oon ATM when appropriate' do
      charger =
        described_class.new(
          source: create(:card_event, atm_network_fee_in_cents: 500)
        )
      expect(charger.type_code).to eq 'out_of_network_atm_fee'
    end

    context 'for subscriptions' do
      let(:source) { SubscriptionInvoice.new(amount_in_cents: 321) }
      it 'returns the subscription code' do
        expect(subject.type_code).to eq 'premium_fee'
      end
    end

    it 'returns foreign oon ATM when appropriate' do
      clearance_event =
        create(:card_event, :auth_capture, :foreign_tx, trace_id: '123abc')
      charger =
        described_class.new(
          source:
            create(
              :card_event,
              trace_id: '123abc',
              atm_network_fee_in_cents: 500,
              foreign_transaction: true
            )
        )
      expect(charger.type_code).to eq 'foreign_out_of_network_atm_fee'
    end

    it 'returns foreign transaction percent when appropriate' do
      tx =
        create(
          :tran,
          clearance_processed_at: Time.current,
          external_trace_id: '123abc'
        )
      clearance_event =
        create(:card_event, :auth_capture, :foreign_tx, trace_id: '123abc')
      charger =
        described_class.new(
          source:
            create(:card_event, foreign_transaction: true, trace_id: '123abc')
        )
      expect(charger.type_code).to eq 'foreign_transaction_fee_percent'
    end

    context 'with a clearance card event' do
      let!(:initial_event) do
        create(
          :card_event,
          :auth_request,
          :foreign_tx,
          atm_network_fee_in_cents: 500,
          trace_id: '123abc',
          message_type: CardEvent::AUTH_REQUEST
        )
      end
      let!(:clearance_event) do
        create(:card_event, :foreign_tx, :auth_capture, trace_id: '123abc')
      end
      let!(:clearance_tx) do
        create(
          :tran,
          external_trace_id: '123abc',
          clearance_processed_at: Time.current
        )
      end

      it 'returns foreign oon ATM when appropriate' do
        charger = described_class.new(source: clearance_event)
        expect(charger.type_code).to eq 'foreign_out_of_network_atm_fee'
      end

      context 'without atm fee' do
        let!(:initial_event) do
          create(
            :card_event,
            :auth_request,
            :foreign_tx,
            trace_id: '123abc',
            message_type: CardEvent::AUTH_REQUEST
          )
        end

        it 'returns foreign transaction percent when appropriate' do
          charger = described_class.new(source: clearance_event)
          expect(charger.type_code).to eq 'foreign_transaction_fee_percent'
        end
      end
    end
  end
end
