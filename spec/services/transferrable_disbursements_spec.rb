require 'rails_helper'

RSpec.describe TransferrableDisbursements do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let(:transfer) do
    create(
      :transfer,
      creator: user, from: counterparty, to: goal, amount_in_cents: 15_000
    )
  end

  let(:disbursements) do
    [
      { amount_in_cents: 2500, to_id: goal.id, to_type: goal.class.to_s },
      {
        amount_in_cents: 12_500, to_id: account.id, to_type: account.class.to_s
      }
    ]
  end

  before do
    AccessibleCounterparty.create(user: user, counterparty: counterparty)
  end

  let(:test_obj) do
    class DisbursementTest
      include TransferrableDisbursements
      include TransferrableLookup

      attr_accessor :obj, :disbursements, :user, :errors

      def initialize(obj:, disbursements:)
        @obj = obj
        @user = obj.creator
        @disbursements = disbursements
        @errors = []
      end

      def data
        @data ||= OpenStruct.new({ disbursements: disbursements })
      end
    end
    DisbursementTest.new(obj: transfer, disbursements: disbursements)
  end
  subject { test_obj }

  describe '#create_disbursements' do
    it 'creates the expected disbursement when valid' do
      expect { subject.create_disbursements }.to change(
        subject.obj.disbursements,
        :count
      ).by(1)
      disb = subject.obj.disbursements
      expect(disb.length).to eq 1
      expect(disb.first.id).to_not eq nil
      effects = disb.first.effects
      expect(effects.first['amount_in_cents']).to eq 2500
      expect(effects.first['to_id']).to eq goal.id
      expect(effects.first['to_type']).to eq goal.class.to_s
      expect(effects.last['amount_in_cents']).to eq 12_500
      expect(effects.last['to_id']).to eq account.id
      expect(effects.last['to_type']).to eq account.class.to_s
    end

    context 'with a counterparty disbursement' do
      let(:disbursements) do
        [
          { amount_in_cents: 2500, to_id: goal.id, to_type: goal.class.to_s },
          {
            amount_in_cents: 12_500,
            to_id: account.id,
            to_type: account.class.to_s
          },
          {
            amount_in_cents: 0,
            to_id: counterparty.id,
            to_type: counterparty.class.to_s
          }
        ]
      end

      it 'skips disbursements that are to a counterparty' do
        expect(subject.data.disbursements.length).to eq 3
        subject.create_disbursements
        expect(
          subject.obj.disbursements.first.effects.map { |e| e['to_type'] }
        ).to match_array %w[Account Subaccount]
      end
    end

    context 'with no disbursements' do
      let(:disbursements) { [] }
      it 'doesnt create a disbursement if there are none to create' do
        expect { subject.create_disbursements }.to_not change(
                        Disbursement,
                        :count
                      )
      end
    end

    context 'with an amount that exceeds the transfer amount' do
      let(:disbursements) do
        [
          { amount_in_cents: 2600, to_id: goal.id, to_type: goal.class.to_s },
          {
            amount_in_cents: 12_500,
            to_id: account.id,
            to_type: account.class.to_s
          }
        ]
      end

      it 'doesnt create a disbursement' do
        expect { subject.create_disbursements }.to_not change(
                        Disbursement,
                        :count
                      )
      end

      it 'appends errors' do
        subject.create_disbursements
        expect(subject.errors.first).to eq(
          {
            disbursements: {
              field: 'amount_in_cents',
              error: 'Exceeds the amount for the transfer'
            }
          }
        )
      end
    end
  end
end
