require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SubscribeToList do
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }
  let(:email) { 'test@askzeta.com' }
  let(:list) { 'joint_account' }

  let(:resolve) { subject.resolve(email: email, list: list) }

  describe '#resolve' do
    it 'returns an error if the email is empty' do
      expect(subject.resolve(email: '', list: list)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes email], message: 'must be valid' }]
         )
    end

    it 'returns an error if the email is malformed' do
      expect(subject.resolve(email: 'test', list: list)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes email], message: 'must be valid' }]
         )
    end

    it 'returns an error if the list is unexpected' do
      expect(subject.resolve(email: email, list: 'uhoh')).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes list], message: 'must be valid' }]
         )
    end

    it 'subscribes to mailchimp if all is valid and returns ok' do
      mc = Lists::Mailchimp.new
      expect(mc).to receive(:subscribe).with(
        email: email, list: list, merge_fields: {}
      )
      expect(Lists::Mailchimp).to receive(:new).and_return mc
      expect(resolve).to eq OpenStruct.new(ok: true, errors: [])
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation subscribeToList($input: SubscribeToListInput!) {
        subscribeToList(input: $input) {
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
        variables: { input: { email: email, list: list } }, context: {}
      )
    end

    it 'should return the expected response' do
      r = response.data.dig('subscribeToList')
      expect(r['ok']).to eq true
      expect(r['errors']).to eq []
    end
  end
end
