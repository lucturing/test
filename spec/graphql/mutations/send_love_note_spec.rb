require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SendLoveNote do
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:email) { 'test@askzeta.com' }
  let(:card_type) { "You're the avocado to my toast" }
  let(:note) { "This one's for the homies who ain't here no more" }

  let(:resolve) do
    subject.resolve(email: email, card_type: card_type, note: note)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes currentUser], message: 'must be signed in'
               }
             ]
           )
      end
    end
  end

  context 'with an authenticated user' do
    it 'returns an error if the email is empty' do
      expect(
        subject.resolve(email: '', card_type: card_type, note: '')
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes email], message: 'must be valid' }]
         )
    end

    it 'returns an error if the email is malformed' do
      expect(
        subject.resolve(email: 'test', card_type: card_type, note: '')
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes email], message: 'must be valid' }]
         )
    end

    it 'returns an error if the note is empty' do
      expect(
        subject.resolve(email: email, card_type: card_type, note: '')
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes note], message: 'must be present' }]
         )
    end

    it 'subscribes to mailchimp if all is valid and returns ok' do
      mc = Lists::Mailchimp.new
      expect(mc).to receive(:subscribe).with(
        email: email,
        list: :sent_with_love,
        merge_fields: {
          'FNAME' => user.first_name,
          'CARD' => card_type,
          'DELIVERY' => 'Digital via email',
          'NOTE' => note,
          'SEMAIL' => user.email
        }
      )
      expect(Lists::Mailchimp).to receive(:new).and_return mc
      expect(resolve).to eq OpenStruct.new(ok: true, errors: [])
    end

    it 'records the timestamp the user sent it' do
      expect(user.sent_love_note_at).to eq nil
      resolve
      expect(user.sent_love_note_at).to_not eq nil
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation sendLoveNote($input: SendLoveNoteInput!) {
        sendLoveNote(input: $input) {
          ok
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: { email: email, card_type: card_type, note: note }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      r = response.data.dig('sendLoveNote')
      expect(r['ok']).to eq true
      expect(r['errors']).to eq []
    end
  end
end
