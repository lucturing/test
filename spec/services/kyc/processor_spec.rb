require 'rails_helper'

RSpec.describe Kyc::Processor do
  let(:person_app) { create :person_application, user: create(:user) }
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
          file_request_link: 'a link!',
          requested_documents: [
            'Driver’s License, State ID, or Passport',
            'Driver’s License, state ID, passport, or birth certificate'
          ],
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
    end
  end
end
