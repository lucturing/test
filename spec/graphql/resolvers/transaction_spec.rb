require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transaction do
  let_it_be(:account) { create(:account) }
  let_it_be(:rel) do
    Relationship.create_couple(
      user: account.users.first,
      partner: account.users.last
    )
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:posted) { create(:tran, :posted_card, account: account) }
  let_it_be(:other_posted) { create(:posted_tran) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(id: posted.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'expects an id' do
        expect { subject.resolve }.to raise_error ArgumentError
      end

      it 'returns returns a specific transaction the user can see' do
        expect(subject.resolve(id: posted.id)).to eq posted
      end

      it 'returns nil if the user doesnt own the transaction' do
        expect(subject.resolve(id: other_posted.id)).to eq nil
      end

      it 'returns nil if the transaction doesnt exist' do
        expect(subject.resolve(id: 1234)).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query transaction($id: ID!) {
          transaction(id: $id) {
            id
            account {
              id
            }
            amountInCents
            categoryName
            category {
              id
              name
            }
            comments {
              id
            }
            displayDate
            description
            goal {
              id
            }
            memories {
              url
              type
            }
            name
            occurredAt
            merchantHoldExpiresAt
            ownership
            ownerAvatarUrl
            pending
            rollup
            transfer {
              id
            }
            transferCompletionEstimate
            cardEvents { id }
            card { id }
            supportConversation { id }
            merchantLocation
            transactionType
            statusTimeline {
              description
              timestamp
              position
              active
            }
            via {
              name
              id
              type
              userHasAccess
            }
            isAutomated
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { id: posted.id }, context: context)
    end

    context 'user has an avatar' do
      let(:query_string) { <<-GRAPHQL }
        query transaction($id: ID!) {
          transaction(id: $id) {
            ownerAvatarUrl(size: 666)
          }
        }
      GRAPHQL

      before do
        posted.update(owner: user)
        posted.owner.profile.update!(
          avatar: create(:asset, key: 'something.png')
        )
      end

      it 'should return the expected response' do
        t = OpenStruct.new(response.data['transaction'])
        expect(t).to have_attributes(
          ownerAvatarUrl: a_string_matching('resize:fit:666:666.+')
        )
      end
    end

    it 'should return the expected response' do
      t = OpenStruct.new(response.data['transaction'])
      expect(t.id).to eq posted.id.to_s
      expect(t.account).to eq({ 'id' => account.id.to_s })
      expect(t.amountInCents).to eq posted.amount_in_cents
      expect(t.categoryName).to eq 'other expense'
      expect(t.category).to eq(
        { 'id' => posted.category.id.to_s, 'name' => 'other expense' }
      )
      expect(t.comments).to eq []
      expect(t.displayDate).to eq posted.display_date&.iso8601
      expect(t.description).to eq posted.description
      expect(t.goal).to eq nil
      expect(t.name).to eq posted.name
      expect(t.card).to eq('id' => posted.card.id.to_s)
      expect(t.occurredAt).to eq posted.occurred_at.to_date.iso8601
      expect(t.merchantHoldExpiresAt).to be nil
      expect(t.ownership).to eq 'shared'
      expect(t.ownerAvatarUrl).to be nil
      expect(t.pending).to eq false
      expect(t.rollup).to be false
      expect(t.transfer).to eq nil
      expect(t.transferCompletionEstimate).to eq nil
      expect(t.memories).to eq []
      expect(t.isAutomated).to eq false
      expect(t.statusTimeline).to eq [
           {
             'active' => false,
             'description' =>
               "#{posted.card.user.first_name.possessive} card swiped",
             'position' => 1,
             'timestamp' => posted.tran_events.first.extended_timestamp.iso8601
           },
           {
             'active' => true,
             'description' => 'Transaction posted',
             'position' => 2,
             'timestamp' => posted.occurred_at.iso8601
           }
         ]
      expect(t.via).to eq(
        'name' => "#{posted.card.user.first_name.possessive} card",
        'id' => posted.card.id.to_s,
        'type' => 'card',
        'userHasAccess' => true
      )
    end
  end
end
