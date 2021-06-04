require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::LimitRestrictions do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limited_object) { create(:card, account: account) }

  let(:context) { { current_admin: admin } }

  let(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      limited_object_type: 'Card',
      limited_object_id: limited_object.id,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: '2021-06-01',
      deactivate_on: '2021-08-01'
    )
  end

  let!(:limit_restriction) do
    LimitRestriction.create(
      creator: user,
      creator_notes: 'hi',
      limited_object_type: 'Card',
      limited_object_id: limited_object.id,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns nil' do
        r =
          described_class.new(object: nil, context: {}, field: nil).resolve(
            limited_object_id: limited_object.id,
            limited_object_type: limit_restriction.limited_object_type
          )
        expect(r).to eq nil
      end
    end

    context 'with an autenticated admin' do
      it 'requires valid params' do
        expect { described_class.new }.to raise_error ArgumentError
        expect {
          subject.resolve(
            limited_object_id: limited_object.id,
            limited_object_type: limit_restriction.limited_object_type
          )
        }.to_not raise_error
      end

      it 'returns the limit restriction with valid params' do
        r =
          subject.resolve(
            limited_object_id: limited_object.id,
            limited_object_type: limit_restriction.limited_object_type
          )

        expect(r.to_a).to eq [limit_restriction]
      end
    end
  end
end
