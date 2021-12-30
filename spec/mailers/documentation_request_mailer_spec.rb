require 'rails_helper'

RSpec.describe DocumentationRequestMailer, type: :mailer do
  describe '#application_manual_review' do
    let(:doc_req) do
      create :documentation_request,
             requested_documents: ['**A picture of your dog**']
    end
    let(:reminder) { false }
    let(:mail) do
      described_class.application_manual_review(
        user: doc_req.user,
        doc_req: doc_req,
        reminder: reminder
      )
    end

    it 'renders the headers' do
      expect(mail.subject).to eq(
        'Zeta Joint Cards Application Review - Documentation Needed'
      )
      expect(mail.to).to eq([doc_req.user.delivery_email])
      expect(mail.from).to eq(['vip@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")
      expect(paragraphs).to eq <<~BODY.chomp
        Hi #{doc_req.user.first_name},
        Looks like we need a little more documentation from you before we can open your Zeta Joint Cards Account. Can you please send us the documents below for us to review? To protect your information, please DO NOT email us these documents! Instead, use  this secure link  to upload your documents. That way, we can all rest assured that your information is safe and sound.
        A picture of your dog
        Feel free to reply to this message if you need any help.
        Thank you, Zeta Concierge 
        The Zeta Joint Card and Joint Account is offered by Piermont Bank, Member FDIC. Zeta Help Inc. is a service provider of the issuing bank. All deposit accounts of the same ownership and/or vesting held at the issuing bank are combined and insured under an FDIC Certificate, up to $500,000. The Zeta Joint Debit Card, provided by Mastercard, may be used everywhere where Mastercard Debit Cards are accepted. 
      BODY
    end
  end
end
