require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::RefundInternalAdjustment do
  let!(:admin) { create(:admin) }
  let!(:account) { create(:account) }

  let!(:internal_account) { create(:internal_account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:adj) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 3000,
      creator: Admin.system_account,
      processing_completed_at: Time.current
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an error' do
        ctx.update(current_admin: nil)
        expect(subject.resolve(id: adj.id)).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires args' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(id: adj.id) }.to_not raise_error
      end
    end
  end
end
