require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::LimitRestrictions do
  let(:admin) { create(:admin) }
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:limit) do
    create(
      :limit_restriction,
      creator: user,
      limit_type: 'ach',
      period: '1',
      activate_at: 1.days.ago,
      activated_at: Time.now.utc,
      deactivated_at: 100.days.from_now,
      deactivate_at: 90.days.from_now,
      amount_in_cents: 10_000,
      creator_notes: 'hi',
      creator_type: 'user'
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        described_class.new(object: nil, context: {}, field: nil).resolve(
          limited_object_id: 1, limited_object_type: 'ach'
        ).to eq nil
      end
    end
  end
end
