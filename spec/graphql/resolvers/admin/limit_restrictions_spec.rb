require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::LimitRestrictions do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:context) { { current_admin: admin } }

  let!(:limit_restriction) do
    create(
      :limit_restriction,
      limited_object: account,
      limit_type: 'ach_debit',
      period: 'day',
      amount_in_cents: 120_000
    )
  end

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns nil' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(
              limited_object_id: account.id,
              limited_object_type: account.class.to_s
            )
        expect(r).to eq nil
      end
    end

    context 'with an autenticated admin' do
      it 'requires valid params' do
        expect { described_class.new }.to raise_error ArgumentError
        expect {
          subject.resolve(
            limited_object_id: account.id,
            limited_object_type: account.class.to_s
          )
        }.to_not raise_error
      end

      it 'returns the limit restriction with valid params' do
        r =
          subject.resolve(
            limited_object_id: account.id,
            limited_object_type: account.class.to_s
          )

        expect(r).to eq [limit_restriction]
      end
    end
  end
end
