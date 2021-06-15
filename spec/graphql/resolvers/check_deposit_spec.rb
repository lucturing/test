require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CheckDeposit do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:t) { Time.now.utc }
  let!(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: t,
      account: account
    )
  end
  let!(:check_deposit_2) do
    create(
      :check_deposit,
      to: create(:account), creator: create(:user), tp_id: '2', account: account
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            id: check_deposit.id
          )
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'return the queried check deposit a user has' do
        expect(subject.resolve(id: check_deposit.id)).to eq check_deposit
      end

      it 'wont return the queried check deposit that doesnt belong to the user' do
        expect(subject.resolve(id: check_deposit_2.id)).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query checkDeposit($id: ID!) {
          checkDeposit(id: $id) {
            id
            amountInCents
            toId
            toType
            to {
              ... on Account {
                id
              }
            }
            memo
            name
            submittedAt
            createdAt
            creatorId
            creator {
              id
            }
            backImageUrl
            frontImageUrl
            tpError
          }
        }
      GRAPHQL
    end

    before do
      allow_any_instance_of(CheckDeposit).to receive(
        :front_image_url
      ).and_return 'front'
      allow_any_instance_of(CheckDeposit).to receive(
        :back_image_url
      ).and_return 'back'
    end

    context 'account type' do
      let(:response) do
        query(
          query_string,
          variables: { id: check_deposit.id }, context: context
        )
      end

      it 'should return the expected response' do
        cd = OpenStruct.new(response.data['checkDeposit'])
        expect(cd.id).to eq check_deposit.id.to_s
        expect(cd.amountInCents).to eq 1234
        expect(cd.toId).to eq account.id.to_s
        expect(cd.toType).to eq 'Account'
        expect(cd.to['id']).to eq account.id.to_s
        expect(cd.memo).to eq 'hi'
        expect(cd.name).to eq 'Mobile Check Deposit'
        expect(cd.submittedAt).to eq t.iso8601
        expect(cd.creatorId).to eq user.id.to_s
        expect(cd.creator['id']).to eq user.id.to_s
        expect(cd.backImageUrl).to eq 'back'
        expect(cd.frontImageUrl).to eq 'front'
        expect(cd.tp_error).to eq nil
      end
    end
  end
end
