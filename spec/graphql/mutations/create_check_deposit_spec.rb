require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateCheckDeposit do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:front_image) do
    Rack::Test::UploadedFile.new(
      "#{Rails.root}/spec/fixtures/images/check_front.jpg",
      'image/jpeg'
    )
  end
  let(:back_image) do
    Rack::Test::UploadedFile.new(
      "#{Rails.root}/spec/fixtures/images/check_back.jpg",
      'image/jpeg'
    )
  end
  let(:args) do
    {
      front_image: front_image,
      back_image: back_image,
      to_id: account.id,
      to_type: account.class.to_s,
      amount_in_cents: 10_000,
      memo: 'This is for a test',
      os_name: 'ios',
      os_version: '14'
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(args)).to eq OpenStruct.new(
             check_deposit: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      context 'front image secure check uploading' do
        before do
          allow_any_instance_of(Treasury::File).to receive(:create).and_return(
            OpenStruct.new(data: { 'id' => 123 })
          )
        end
        it 'uploads the front image to the secure check uploader' do
          uploader = SecureFiles::CheckImageUploader.new
          expect(uploader).to receive(:process).and_return(
            OpenStruct.new(response: { statu: 200 })
          )
          expect(SecureFiles::CheckImageUploader).to receive(:new).with(
            file: front_image
          ).and_return uploader
          subject.resolve(**args)
        end

        it 'raises an error if the front image wasnt uploaded to the secure check uploader' do
          uploader = SecureFiles::CheckImageUploader.new
          expect(uploader).to receive(:process).and_return(
            OpenStruct.new(response: { statu: 500 })
          )
          expect(SecureFiles::CheckImageUploader).to receive(:new).with(
            file: front_image
          ).and_return uploader
          expect(subject.resolve(**args)).to eq OpenStruct.new(
               check_deposit: nil,
               errors: [
                 {
                   path: %w[attributes frontImage],
                   message: 'encountered an error while uploading.'
                 }
               ]
             )
        end
      end

      context 'back image secure check uploading' do
        before do
          allow_any_instance_of(Treasury::File).to receive(:create).and_return(
            OpenStruct.new(data: { 'id' => 123 })
          )
          allow(subject).to receive(:upload_front_image).and_return [
                                                    OpenStruct.new(
                                                      response: { statu: 200 }
                                                    ),
                                                    OpenStruct.new(
                                                      data: { 'id' => 123 }
                                                    )
                                                  ]
        end
        it 'uploads the back image to the secure check uploader' do
          uploader = SecureFiles::CheckImageUploader.new
          expect(uploader).to receive(:process).and_return(
            OpenStruct.new(response: { statu: 200 })
          )
          expect(SecureFiles::CheckImageUploader).to receive(:new).with(
            file: back_image
          ).and_return uploader
          subject.resolve(**args)
        end

        it 'raises an error if the back image wasnt uploaded to the secure check uploader' do
          uploader = SecureFiles::CheckImageUploader.new
          expect(uploader).to receive(:process).and_return(
            OpenStruct.new(response: { statu: 500 })
          )
          expect(SecureFiles::CheckImageUploader).to receive(:new).with(
            file: back_image
          ).and_return uploader
          expect(subject.resolve(**args)).to eq OpenStruct.new(
               check_deposit: nil,
               errors: [
                 {
                   path: %w[attributes backImage],
                   message: 'encountered an error while uploading.'
                 }
               ]
             )
        end
      end
    end
  end

  # describe 'integration' do
  #   let(:mutation_string) do
  #     <<-GRAPHQL
  #     mutation createGoals($input: CreateGoalsInput!) {
  #       createGoals(input: $input) {
  #         goals {
  #           id
  #           nickname
  #           goalType
  #           targetAmountInCents
  #         }
  #       }
  #     }
  #     GRAPHQL
  #   end
  #   let(:goal_data) do
  #     {
  #       nickname: 'General',
  #       goal_type: 'general',
  #       target_amount_in_cents: 10_000
  #     }
  #   end

  #   let(:response) do
  #     mutation(
  #       mutation_string,
  #       variables: { input: { goals: [goal_data] } }, context: ctx
  #     )
  #   end

  #   it 'should return the expected response' do
  #     goals = response.data.dig('createGoals', 'goals')
  #     goal = goals.first
  #     expect(goal).to be_present
  #     expect(goal['id']).to_not eq nil
  #     expect(goal['nickname']).to eq 'General'
  #     expect(goal['goalType']).to eq 'general'
  #     expect(goal['targetAmountInCents']).to eq 10_000
  #   end
  # end
end
