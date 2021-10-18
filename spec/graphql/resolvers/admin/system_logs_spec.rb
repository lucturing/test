require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::SystemLogs do
  let(:admin) { create(:admin) }
  let(:account) { create(:account, bank_client: 'fbo') }
  let(:user) { account.users.first }

  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123'
    )
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, field: nil, context: ctx) }

  let(:system_log) do
    create(
      :system_log,
      context: 'warn',
      event: 'account_auto_locked',
      message: 'First transfer for account returned with code',
      data: {
        transfer_id: transfer.id,
        error_code: 'R01'
      },
      object: account
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(id: account.id)
        ).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'requires arguments' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(id: account.id) }.to_not raise_error
      end

      it 'with valid args returns systems logs for that account' do
        expect(subject.resolve(id: account.id)).to eq [system_log]
      end
    end
  end
end
