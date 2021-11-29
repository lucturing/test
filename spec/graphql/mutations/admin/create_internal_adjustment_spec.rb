require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateInternalAdjustment do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }

  let(:amount) { 100_000 }
  let(:direction) { 'debit' }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      ctx.update(current_admin: nil)
      expect(
        subject.resolve(
          id: account.id,
          amount_in_cents: amount,
          direction: direction
        )
      ).to eq OpenStruct.new(
           ok: false,
           errors: [path: %w[attributes admin], message: 'must be signed in']
         )
    end
  end
end
