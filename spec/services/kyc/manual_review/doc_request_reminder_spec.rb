require 'rails_helper'

RSpec.describe Kyc::ManualReview::DocRequestReminder do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:account_app) do
    create(:account_application, status: Treasury::Utils::MANUAL_REVIEW)
      .tap do |obj|
      obj.update(person_applications: [doc_req.source, partner_app])
      obj
    end
  end

  let!(:user_app) do
    create :person_application, awaiting_documentation: true, user: user
  end

  let!(:partner_app) do
    create :person_application, awaiting_documentation: false, user: partner
  end

  let!(:doc_req) do
    create(
      :documentation_request,
      user: user,
      folder_id: 'folder_ID',
      file_request_link: 'file.request.link',
      sent_at: sent_at,
      source: user_app
    )
  end

  let(:sent_at) { 3.days.ago }
  let(:content_modified_at) { '2012-12-12T10:53:43-08:00' }
  subject { described_class.new(account_application: account_app) }

  let(:process) { subject.process }

  describe '#process' do
    before do
      allow_any_instance_of(Vault::Adapters::Box).to receive(:get).and_return(
        folder_resp
      )
    end

    context 'documents have not been uploaded' do
      let(:folder_resp) do
        build :box_api_response,
              body: {
                'id': doc_req.folder_id,
                'content_modified_at': content_modified_at,
                'item_collection': {
                  'entries': [],
                  'total_count': 0
                }
              }
      end

      it 'resends the documentation request mailer' do
        doc_mailer_double = double('hi im mail', deliver: :true)

        expect(DocumentationRequestMailer).to receive(
            :application_manual_review
          )
          .with(user: user, doc_req: doc_req, reminder: true)
          .and_return(doc_mailer_double)
        expect(doc_mailer_double).to receive(:deliver)
        process
      end

      it 'resends the partner mailer' do
        partner_mailer_double =
          double('hi im mail for the partner', deliver: :true)

        expect(DocumentationRequestMailer).to receive(:partner_manual_review)
          .with(user: partner_app.user, account_application: account_app)
          .and_return(partner_mailer_double)
        expect(partner_mailer_double).to receive(:deliver)
        process
      end

      it 'fails if the doc req was never initially sent' do
        doc_req.update!(sent_at: nil)
        expect(
          DocumentationRequestMailer
        ).to_not receive :application_manual_review
        process
      end

      it 'sends followup if the doc req reminder has already been sent' do
        doc_req.update(reminder_sent_at: 1.hours.ago)
        expect(
          DocumentationRequestMailer
        ).to_not receive :application_manual_review

        expect(Mailchimp::Journeys).to receive(:new)
          .with(
            user: user,
            journey_name:
              Kyc::ManualReview::DocRequestReminder::NEEDS_DOCS_JOURNEY
          )
          .and_call_original
        expect(Mailchimp::Journeys).to receive(:new)
          .with(
            user: partner,
            journey_name:
              Kyc::ManualReview::DocRequestReminder::PARTNER_NEEDS_DOCS_JOURNEY
          )
          .and_call_original
        process
      end

      context 'account application is archived' do
        before { account_app.update(archived_at: Time.current) }

        it 'does not resend the documentation request mailer' do
          expect(DocumentationRequestMailer).to_not(
            receive(:application_manual_review)
          )

          process
        end

        it 'marks the doc_req as completed' do
          expect { process }.to change { doc_req.reload.completed_at }
            .from(nil)
            .to(account_app.updated_at)
        end
      end

      context 'account application is rejected' do
        before { account_app.update(status: Treasury::Utils::REJECTED_STATUS) }

        it 'does not resend the documentation request mailer' do
          expect(DocumentationRequestMailer).to_not(
            receive(:application_manual_review)
          )

          process
        end

        it 'marks the doc_req as completed' do
          expect { process }.to change { doc_req.reload.completed_at }
            .from(nil)
            .to(account_app.updated_at)
        end
      end

      context 'account application has an account' do
        before { account_app.update(account: create(:account)) }

        it 'does not resend the documentation request mailer' do
          expect(DocumentationRequestMailer).to_not(
            receive(:application_manual_review)
          )

          process
        end

        it 'marks the doc_req as completed' do
          expect { process }.to change { doc_req.reload.completed_at }
            .from(nil)
            .to(account_app.updated_at)
        end
      end
    end

    context 'documents have been uploaded' do
      let(:folder_resp) do
        build :box_api_response,
              body: {
                'id': doc_req.folder_id,
                'content_modified_at': content_modified_at,
                'item_collection': {
                  'entries': [{ 'id': 12_345, 'name': 'my_id.pdf' }],
                  'total_count': 1
                }
              }
      end

      it 'does not resend the documentation request mailer' do
        expect(DocumentationRequestMailer).to_not(
          receive(:application_manual_review)
        )

        process
      end

      it 'marks the doc_req as completed' do
        expect { process }.to change { doc_req.reload.completed_at }
          .from(nil)
          .to(Time.parse(content_modified_at))
      end
    end

    context 'folder ID is missing' do
      let(:folder_resp) { build :box_api_response }
      let!(:doc_req) do
        create(
          :documentation_request,
          user_id: user.id,
          folder_id: nil,
          sent_at: sent_at,
          source: user_app
        )
      end

      it 'raises an error' do
        expect { process }.to raise_error(
          described_class::FatalError,
          'Folder ID is missing'
        )
      end
    end

    context 'Box API cannot be reached' do
      let(:folder_resp) { build :box_api_response, status: 500 }

      it 'raises an error' do
        expect { process }.to raise_error(
          described_class::RetriableError,
          'Box API could not be reached successfully (status 500; response {}).'
        )
      end
    end
  end
end
