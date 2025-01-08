module Vault
  class Client
    TP_FBO_KEY = 'fbo'
    TP_MISER_KEY = 'miser'
    ALL_CLIENTS = [TP_MISER_KEY, TP_FBO_KEY]

    attr_reader :context

    def initialize(context: TP_FBO_KEY)
      @context = context
    end

    def online?
      health_check_api.online?
    end

    #################
    #    Adapters   #
    #################
    def treasury_adapter
      @adapter ||=
        (context == TP_FBO_KEY ? Adapters::Fbo.new : Adapters::Miser.new)
        .adapter
    end

    def box_adapter
      @box_adapter ||= Adapters::Box.adapter
    end

    def affirm_adapter
      @affirm_adapter ||= Adapters::AffirmApi.adapter
    end

    def alloy_adapter
      @alloy_adapter ||= Adapters::AlloyApi.adapter
    end

    def astra_adapter
      @astra_adapter ||= Adapters::AstraApi.adapter
    end

    def sardine_adapter
      @sardine_adapter ||= Adapters::SardineApi.adapter
    end

    def april_adapter
      @april_adapter ||= Adapters::AprilApi.adapter
    end

    def april_partner_adapter
      @april_adapter ||= Adapters::AprilPartnerApi.adapter
    end

    #################
    #     APIs      #
    #################
    def account_api
      @account_api ||=
        Interfaces::Treasury::Account.new(client: treasury_adapter)
    end

    def affirm_user_api
      @affirm_user_api ||= Interfaces::Affirm::User.new(client: affirm_adapter)
    end

    def ach_api
      @ach_api ||= Interfaces::Treasury::Ach.new(client: treasury_adapter)
    end

    def alloy_evaluation_api
      @alloy_evaluation_api ||=
        Interfaces::Alloy::Evaluation.new(client: alloy_adapter)
    end

    def alloy_journey_api
      @alloy_journey_api ||=
        Interfaces::Alloy::Journey.new(client: alloy_adapter)
    end

    def alloy_entity_api
      @alloy_entity_api ||=
        Interfaces::Alloy::Entity.new(client: alloy_adapter)
    end

    def apply_api
      @apply_api ||= Interfaces::Treasury::Apply.new(client: treasury_adapter)
    end

    def apply_additional_api
      @apply_additional_api ||=
        Interfaces::Treasury::ApplyAdditional.new(client: treasury_adapter)
    end

    def april_data_model_api
      @april_data_model_api ||=
        Interfaces::April::DataModel.new(client: april_adapter)
    end

    def april_list_api
      @april_list_api ||= Interfaces::April::List.new(client: april_adapter)
    end

    def astra_identity_api
      @astra_identity_api ||=
        Interfaces::Astra::Identity.new(client: astra_adapter)
    end

    def astra_user_intent_api
      @astra_user_intent_api ||=
        Interfaces::Astra::UserIntent.new(client: astra_adapter)
    end

    def astra_authorize_api
      @astra_authorize_api ||=
        Interfaces::Astra::Authorize.new(client: astra_adapter)
    end

    def astra_cards_api
      @astra_cards_api ||= Interfaces::Astra::Cards.new(client: astra_adapter)
    end

    def astra_routines_api
      @astra_routines_api ||=
        Interfaces::Astra::Routines.new(client: astra_adapter)
    end

    def astra_transfers_api
      @astra_transfers_api ||=
        Interfaces::Astra::Transfers.new(client: astra_adapter)
    end

    def astra_accounts_api
      @astra_accounts_api ||=
        Interfaces::Astra::Accounts.new(client: astra_adapter)
    end

    def bill_counterparty_api
      @bill_counterparty_api ||=
        Interfaces::Treasury::BillCounterparty.new(client: treasury_adapter)
    end

    def bill_payment_api
      @bill_payment_api ||=
        Interfaces::Treasury::BillPayment.new(client: treasury_adapter)
    end

    def book_api
      @book_api ||= Interfaces::Treasury::Book.new(client: treasury_adapter)
    end

    def box_folder_api
      @box_folder_api ||= Interfaces::Box::Folder.new(client: box_adapter)
    end

    def box_file_request_api
      @box_file_request_api ||=
        Interfaces::Box::FileRequest.new(client: box_adapter)
    end

    def digital_wallet_api
      @digitial_wallet_api ||=
        Interfaces::Treasury::DigitalWallet.new(client: treasury_adapter)
    end

    def card_api
      @card_api ||= Interfaces::Treasury::Card.new(client: treasury_adapter)
    end

    def card_event_api
      @card_event_api ||=
        Interfaces::Treasury::CardEvent.new(client: treasury_adapter)
    end

    def card_product_api
      @card_product_api ||=
        Interfaces::Treasury::CardProduct.new(client: treasury_adapter)
    end

    def check_api
      @check_api ||= Interfaces::Treasury::Check.new(client: treasury_adapter)
    end

    def check_deposit_api
      @check_deposit_api ||=
        Interfaces::Treasury::CheckDeposit.new(client: treasury_adapter)
    end

    def counterparty_api
      @counterparty_api ||=
        Interfaces::Treasury::Counterparty.new(client: treasury_adapter)
    end

    def file_api
      @file_api ||= Interfaces::Treasury::File.new(client: treasury_adapter)
    end

    def health_check_api
      @uptime_api ||=
        Vault::Interfaces::Treasury::HealthCheck.new(client: treasury_adapter)
    end

    def incoming_ach_api
      @incoming_ach_api ||=
        Vault::Interfaces::Treasury::IncomingAch.new(client: treasury_adapter)
    end

    def kyc_api
      @kyc_api ||=
        Vault::Interfaces::Treasury::Kyc.new(client: treasury_adapter)
    end

    def ofac_screening_api
      @ofac_screening_api ||=
        Vault::Interfaces::Alloy::OfacScreening.new(client: alloy_adapter)
    end

    def merchant_api
      @merchant_api ||=
        Interfaces::Treasury::Merchant.new(client: treasury_adapter)
    end

    def merchant_hold_api
      @merchant_hold_api ||=
        Interfaces::Treasury::MerchantHold.new(client: treasury_adapter)
    end

    def person_application_api
      @person_application_api ||=
        Interfaces::Treasury::PersonApplication.new(client: treasury_adapter)
    end

    def person_api
      @person_api ||= Interfaces::Treasury::Person.new(client: treasury_adapter)
    end

    def sardine_bank_api
      @sardine_bank_api ||=
        Interfaces::Sardine::Bank.new(client: sardine_adapter)
    end

    def sardine_customer_api
      @sardine_customer_api ||=
        Interfaces::Sardine::Customer.new(client: sardine_adapter)
    end

    def sardine_feedback_api
      @sardine_feedback_api ||=
        Interfaces::Sardine::Feedback.new(client: sardine_adapter)
    end

    def sardine_risk_api
      @sardine_risk_api ||=
        Interfaces::Sardine::Risk.new(client: sardine_adapter)
    end

    def sardine_sanctions_api
      @sardine_sanctions_api ||=
        Interfaces::Sardine::Sanctions.new(client: sardine_adapter)
    end

    def statement_api
      @statement_api ||=
        Interfaces::Treasury::Statement.new(client: treasury_adapter)
    end

    def tax_document_api
      @tax_document_api ||= Interfaces::Treasury::TaxDocument.new(client: treasury_adapter)
    end

    def transaction_api
      @transaction_api ||=
        Interfaces::Treasury::Transaction.new(client: treasury_adapter)
    end

    def wire_api
      @wire_api ||= Interfaces::Treasury::Wire.new(client: treasury_adapter)
    end
  end
end
