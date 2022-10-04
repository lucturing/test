require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateNote do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) do
    subject.resolve(
      source_id: source.id,
      source_type: source.class.name,
      body: 'hi there'
    )
  end

  context 'user is not signed in' do
    let(:source) { create :tran }
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(resolve).to eq OpenStruct.new(
           source: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with valid arguments' do
    let(:source) { create :tran, account: account }
    it 'creates the note' do
      expect { resolve }.to change(Note, :count).by(1)
      expect(source.reload.notes.last.body).to eq 'hi there'
    end

    it 'returns the source' do
      response = resolve
      expect(response[:source]).to eq source.reload
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation createNote($input: CreateNoteInput!) {
          createNote(input: $input) {
            source {
              ... on Transaction {
                id
                notes {
                  id
                  body
                }
              }
              ... on Bill {
                id
                notes: userNotes {
                  id
                  body
                }
              }
              ... on Goal {
                id
                notes {
                  id
                  body
                }
              }
              ... on Transfer {
                id
                notes: userNotes {
                  id
                  body
                }
              }
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:tran) { create :tran, account: account }
    let(:transfer) { create :transfer, account: account }
    let(:bill) { create :bill, account: account }
    let(:goal) { create :goal, account: account }

    let(:sources) { [tran, transfer, bill, goal] }

    let(:response) do
      ->(source) do
        mutation(
          query_string,
          variables: {
            input: {
              source_id: source.id,
              source_type: source.class.name,
              body: 'hi there'
            }
          },
          context: {
            current_user: user
          }
        )
      end
    end

    it 'should return the expected response for all valid sources' do
      sources.each do |source|
        s = OpenStruct.new(response[source].data['createNote']['source'])
        expect(s.id).to eq source.id.to_s
        expect(s.notes.empty?).to eq false
        expect(s.notes.last['body']).to eq 'hi there'
      end
    end
  end
end
