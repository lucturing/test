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
  let_it_be(:partner) { account.users.last }
  let_it_be(:posted) do
    create(:tran, :posted_card, account: account, owner: partner)
  end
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
            owner {
              id
              avatarColor
            }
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
      expect(t).to have_attributes(
        id: posted.id.to_s,
        account: {
          'id' => account.id.to_s
        },
        amountInCents: posted.amount_in_cents,
        categoryName: 'other expense',
        category: {
          'id' => posted.category.id.to_s,
          'name' => 'other expense'
        },
        comments: [],
        displayDate: posted.display_date&.iso8601,
        description: posted.description,
        goal: nil,
        memories: [],
        name: posted.name,
        occurredAt: posted.occurred_at.to_date.iso8601,
        merchantHoldExpiresAt: nil,
        ownership: 'partner',
        ownerAvatarUrl: nil,
        owner: {
          'id' => posted.owner.id.to_s,
          'avatarColor' => Types::UserType::AVATAR_COLORS[:P2]
        },
        pending: false,
        rollup: false,
        transfer: nil,
        transferCompletionEstimate: nil,
        isAutomated: false,
        via: {
          'name' => "#{posted.card.user.first_name.possessive} card",
          'id' => posted.card.id.to_s,
          'type' => 'card',
          'userHasAccess' => true
        },
        statusTimeline: [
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
      )
    end
  end
end
