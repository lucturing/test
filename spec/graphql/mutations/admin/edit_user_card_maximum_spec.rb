require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditUserCardMaximum do
  let!(:admin) { create(:admin, first_name: 'Admineroni') }
  let!(:user) { create(:user) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: user.id)).to eq OpenStruct.new(
             user: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      context 'setting active_card_limit_override' do
        let(:params) { { id: user.id, active_card_limit_override: 5 } }
        it 'records a system log' do
          expect { subject.resolve(**params) }.to(
            change { SystemLog.count }.by(1)
          )

          expect(SystemLog.last).to have_attributes(
            context: 'admin_action',
            event: 'admin_edit_user_card_maximum',
            message:
              "Admineroni updated the maximum active card count for User ##{user.id} to 5",
            source: user,
            data: params.stringify_keys,
            creator: admin
          )
        end

        it 'records an admin log' do
          expect { subject.resolve(**params) }.to change { AdminLog.count }.by(
            1
          )

          expect(AdminLog.last).to have_attributes(
            action: described_class.name,
            params: params.stringify_keys,
            admin: admin,
            ip_address: nil,
            browser: nil
          )
        end

        it 'updates the user' do
          expect { subject.resolve(**params) }.to change {
              user.reload.active_card_limit_override
            }
            .from(nil)
            .to(5)
        end
      end
    end

    context 'clearing active_card_limit_override' do
      let(:params) { { id: user.id, clear_active_card_limit_override: true } }

      it 'records a system log' do
        expect { subject.resolve(**params) }.to(
          change { SystemLog.count }.by(1)
        )

        expect(SystemLog.last).to have_attributes(
          context: 'admin_action',
          event: 'admin_edit_user_card_maximum',
          message:
            "Admineroni cleared the maximum active card count override for User ##{user.id}",
          source: user,
          data: params.stringify_keys,
          creator: admin
        )
      end

      it 'records an admin log' do
        expect { subject.resolve(**params) }.to change { AdminLog.count }.by(1)

        expect(AdminLog.last).to have_attributes(
          action: described_class.name,
          params: params.stringify_keys,
          admin: admin,
          ip_address: nil,
          browser: nil
        )
      end

      it 'updates the user' do
        user.update(active_card_limit_override: 5)
        expect { subject.resolve(**params) }.to change {
            user.reload.active_card_limit_override
          }
          .from(5)
          .to(nil)
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
    mutation adminEditUserCardMaximum($input: AdminEditUserCardMaximumInput!) {
      adminEditUserCardMaximum(input: $input) {
        user {
          activeCardLimitOverride
        }
        errors {
          path
          message
        }
      }
    }
  GRAPHQL

    let(:params) { { id: user.id, active_card_limit_override: 5 } }

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['adminEditUserCardMaximum']).to match(
        'user' => {
          'activeCardLimitOverride' => 5
        },
        'errors' => []
      )
    end
  end
end
