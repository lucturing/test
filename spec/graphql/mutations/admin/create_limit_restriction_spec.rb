require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateLimitRestriction do
  let(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:user) { account.users.first }

  let!(:limited_object) { create(:card, account: account) }

  let(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      creator_notes: 'hi',
      limited_object_type: 'Card',
      limited_object_id: limited_object.id,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: '2021-06-01',
      deactivate_on: '2021-08-01'
    )
  end

  let(:limit_restriction) do
    LimitRestriction.new(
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

  let(:context) { { current_admin: admin } }

  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end

  let(:resolve) do
    subject.resolve(
      user_id: user.id,
      creator_notes: 'hi',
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

      context 'without a limited object' do
        it 'returns an error ' do
          r =
            subject.resolve(
              user_id: user.id,
              limit_type: params.limit_type,
              limited_object_id: '1234',
              limited_object_type: 'Card',
              period: params.period,
              amount_in_cents: params.amount_in_cents,
              activate_on: params.activate_on,
              deactivate_on: params.deactivate_on
            )
          expect(r).to eq OpenStruct.new(
               limit_restriction: nil,
               errors: [
                 path: %w[attributes limitedObject], message: 'not found'
               ]
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation adminCreateLimitRestriction($input: CreateLimitRestrictionInput!) {
          adminCreateLimitRestriction(input: $input) {
            limitRestriction {
              id
              amountInCents
              activateOn
              creatorNotes
              limitType
              limitedObjectType
              limitedObjectId
              period
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'adminCreateLimitRestriction type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              user_id: user.id,
              limited_object_id: limited_object.id.to_s,
              limited_object_type: params.limited_object_type,
              limit_type: params.limit_type,
              amount_in_cents: params.amount_in_cents,
              period: params.period,
              activate_on: params.activate_on,
              deactivate_on: params.deactivate_on,
              creator_notes: params.creator_notes
            }
          },
          context: { current_admin: admin }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCreateLimitRestriction']['errors']).to eq []
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'amountInCents'
          ]
        ).to eq limit_restriction.amount_in_cents
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'activateOn'
          ].to_date
        ).to eq limit_restriction.activate_on
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'creatorNotes'
          ]
        ).to eq limit_restriction.creator_notes
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'limitType'
          ]
        ).to eq limit_restriction.limit_type
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'limitedObjectType'
          ]
        ).to eq limit_restriction.limited_object_type
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'limitedObjectId'
          ]
        ).to eq limit_restriction.limited_object_id.to_s
        expect(
          response.data['adminCreateLimitRestriction']['limitRestriction'][
            'period'
          ]
        ).to eq limit_restriction.period
      end
    end
  end
end
