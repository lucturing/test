require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::ZetaPayees do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:other_user) do
    create(:user).tap { |u| u.zeta_tags.create(name: 'SomeGuy99') }
  end
  let(:user_with_private_tag) do
    create(:user).tap do |u|
      u.zeta_tags.create(name: 'SomeGoob66', deleted_at: Time.current)
    end
  end

  let!(:zeta_pay_account_1) do
    create(:account, owners: [other_user], zeta_pay_eligible: true)
  end
  let!(:zeta_pay_account_2) do
    create(:account, owners: [user_with_private_tag], zeta_pay_eligible: true)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      context 'with no payees' do
        it 'returns an empty response' do
          expect(subject.resolve.to_a).to eq []
        end
      end

      context 'with valid payees' do
        let!(:household) do
          create(:household, members: [user, other_user, user_with_private_tag])
        end

        it 'returns payees a user has' do
          expect(subject.resolve.to_a).to contain_exactly(other_user)
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query zetaPayees {
          zetaPayees {
            id
            name
            firstName
            lastName
            zetaPayAccountId
            zetaTag
          } 
        }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: context) }
    let!(:household) do
      create(:household, members: [user, other_user, user_with_private_tag])
    end

    it 'should return the expected response' do
      puts response.inspect unless response.errors.blank?

      expect(response.data['zetaPayees']).to contain_exactly(
        {
          id: other_user.id.to_s,
          name: other_user.name,
          firstName: other_user.first_name,
          lastName: other_user.last_name,
          zetaPayAccountId: zeta_pay_account_1.id.to_s,
          zetaTag: 'SomeGuy99'
        }.stringify_keys
      )
    end
  end
end
