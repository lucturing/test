require 'rails_helper'

RSpec.describe Kyc::Processor do
  let(:person_app) { create :person_application, user: create(:user) }
  let(:partner_app) do
    create :person_application,
           awaiting_documentation: false,
           user: create(:user)
  end

  let!(:account_app) do
    create :account_application,
           status: 'manual_review',
           person_application_ids: [person_app.id, partner_app.id]
  end
  let(:datum) do
    create :kyc_datum,
           :manual_review,
           person_application: person_app,
           outcome_reasons: ['Denied KYC', 'DOB Not Verified']
  end
  subject { described_class.new(datum) }

  describe '#process' do
    context 'datum indicates manual review' do
      before do
        allow_any_instance_of(Vault::Adapters::Box).to receive(:post)
          .and_return(build :box_api_response, body: { url: 'a link!' })
      end

      it 'marks the related person application as awaiting documentation' do
        expect { subject.process }.to change {
            person_app.awaiting_documentation
          }
          .from(false)
          .to(true)
      end

      it 'creates a documentation request' do
        expect { subject.process }.to(
          change { DocumentationRequest.count }.by(1)
        )

        expect(
          DocumentationRequest.find_by(source: person_app)
        ).to have_attributes(
          user: person_app.user,
          file_request_link: 'https://app.box.com/a link!',
          requested_documents: [Kyc::ManualReview::OutcomeMapper::GOVT_ID_COPY],
          internal_note:
            "Automatically triggered by manual review for PersonApplication #{person_app.id}"
        )
      end

      it 'sends an email for documentation request' do
        mail_double = double('its a mail', deliver: :true)

        expect(DocumentationRequestMailer).to receive(
            :application_manual_review
          )
          .with(user: person_app.user, doc_req: a_kind_of(DocumentationRequest))
          .and_return(mail_double)

        expect(mail_double).to receive(:deliver)

        subject.process
      end

      it 'sends an email to the partner' do
        partner_mail_double =
          double('its a mail for the partner', deliver: :true)

        expect(DocumentationRequestMailer).to receive(:partner_manual_review)
          .with(user: person_app.user)
          .and_return(partner_mail_double)

        expect(partner_mail_double).to receive(:deliver)

        subject.process
      end

      context 'datum has already been processed' do
        before { datum.update!(processed_at: Time.current) }

        it 'does not create a documentation request' do
          expect { subject.process }.to_not(
            change { DocumentationRequest.count }
          )
        end
      end

      context 'request has already been sent' do
        let!(:existing_req) do
          create :documentation_request,
                 sent_at: 1.minutes.ago,
                 user: person_app.user,
                 source: person_app,
                 requested_documents:
                   Kyc::ManualReview::OutcomeMapper.new(datum.outcome_reasons)
                     .human_readable,
                 internal_note:
                   "Automatically triggered by manual review for PersonApplication #{person_app.id}"
        end

        it 'does not create a documentation request' do
          expect(DocumentationRequestMailer).to_not(
            receive(:application_manual_review)
          )
          expect { subject.process }.to_not(
            change { DocumentationRequest.count }
          )
        end
      end
    end
  end
end
