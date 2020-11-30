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

    it 'subscribes to mailchimp if all is valid and returns ok' do
      conn = Faraday.new(url: 'http://localhost:3000')
      expect(conn).to receive(:post)
      expect(Faraday).to receive(:new).with(
        url: ENV['HIVE_URL']
      ).and_return conn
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
      conn = Faraday.new(url: 'http://localhost:3000')
      expect(conn).to receive(:post)
      expect(Faraday).to receive(:new).with(
        url: ENV['HIVE_URL']
      ).and_return conn
      r = response.data.dig('subscribeToList')
      expect(r['ok']).to eq true
      expect(r['errors']).to eq []
    end
  end
end
