require 'rails_helper'

describe Mutations::SubmitAccountApplication do
  let!(:product) { create(:product, name: 'Sandbox Checking') }
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns an error response' do
        expect(subject.resolve).to eq OpenStruct.new(
          account_application: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      let(:application) { create(:account_application, user: user) }

      before do
        allow(user).to receive_message_chain(:account_applications, :create).and_return application
      end

      it 'returns an error if the application is invalid' do
        expect(subject.resolve).to eq OpenStruct.new(
          account_application: application,
          errors: [
            {
              path: ["attributes", "city"],
              message: "must be present"
            }, {
              path: ["attributes", "dateOfBirth"],
              message: "must be present"
            }, {
              path: ["attributes", "individualAnnualIncome"],
              message: "must be present"
            }, {
              path: ["attributes", "occupation"],
              message: "must be present"
            }, {
              path: ["attributes", "payFrequency"],
              message: "must be present"
            }, {
              path: ["attributes", "sourceOfIncome"],
              message: "must be present"
            }, {
              path: ["attributes", "state"],
              message: "must be present"
            }, {
              path: ["attributes", "streetAddress1"],
              message: "must be present"
            }, {
              path: ["attributes", "zipcode"],
              message: "must be present"
            }
          ]
        )
      end

      context 'thats being submitted now' do
        let(:resolve) { subject.resolve }

        it 'submits a valid application and returns a success response if successful' do
          expect(application).to receive(:valid_for_submission?).and_return true
          expect(application).to receive(:submit)
          expect(application).to receive(:success?).and_return true
          expect(resolve).to eq OpenStruct.new(
            account_application: application,
            errors: []
          )
        end

        it 'submits a valid application and returns an error response if not successful' do
          expect(application).to receive(:valid_for_submission?).and_return true
          expect(application).to receive(:submit)
          expect(application).to receive(:success?).and_return false
          expect(application).to receive(:response).and_return 'invalid parameters'
          expect(resolve).to eq OpenStruct.new(
            account_application: application,
            errors: [
              {
                path: ['attributes', 'response'],
                message: 'invalid parameters'
              }
            ]
          )
        end
      end

      context 'thats being submitted async' do
        let(:resolve) { subject.resolve(submit_now: false) }

        it 'enqueues a job to handle account submittal and returns a success response' do
          expect(application).to receive(:valid_for_submission?).and_return true
          expect(AccountApplications::SubmissionJob).to receive(:perform_later).with(id: application.id)
          expect(resolve).to eq OpenStruct.new(
            account_application: application,
            errors: []
          )
        end
      end
    end
  end
end