require 'rails_helper'

RSpec.describe TransferrableDisbursements do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:goal) { create(:goal, creator: user, user_ids: account.user_ids) }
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

      attr_accessor :obj, :disbursements, :user

      def initialize(obj:, disbursements:)
        @obj = obj
        @user = obj.creator
        @disbursements = disbursements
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
    end
  end
end
