require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateLimitRestriction do
  let(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:user) { account.users.first }

  let(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      limited_object_type: 'Card',
      limited_object_id: 1234,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: '2021-06-01',
      deactivate_on: '2021-08-01'
    )
  end

  let(:context) { { current_admin: admin } }

  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end

  let(:resolve) do
    subject.resolve(
      user_id: user.id,
      limit_type: params.limit_type,
      limited_object_id: params.limited_object_id,
      limited_object_type: params.limited_object_type,
      period: params.period,
      amount_in_cents: params.amount_in_cents,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             limit_restriction: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error if creator id cant be found' do
        expect(
          subject.resolve(
            user_id: '1234',
            limit_type: params.limit_type,
            limited_object_id: params.limited_object_id,
            limited_object_type: params.limited_object_type,
            period: params.period,
            amount_in_cents: params.amount_in_cents,
            activate_on: params.activate_on,
            deactivate_on: params.deactivate_on
          )
        ).to eq OpenStruct.new(
             limit_restriction: nil,
             errors: [path: %w[attributes id], message: 'not found']
           )
      end

      it 'returns an error with no limited object' do
        expect(resolve).to eq OpenStruct.new(
             limit_restriction: nil,
             errors: [path: %w[attributes limitedObject], message: 'not found']
           )
      end

      it 'returns the limit restriction with valid params' do
        r = resolve
        binding.pry
      end
    end
  end
end
