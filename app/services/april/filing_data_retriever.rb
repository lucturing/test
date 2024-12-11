module April
  class FilingDataRetriever
    attr_reader :tax_filing, :response

    def initialize(tax_filing:)
      @tax_filing = tax_filing
    end

    def filing_data
      return @filing_data if @filing_data

      @response = get_filing_data
      if @response.status == 403 || @response.status == 443
        Rails.cache.delete("april-jwt-#{tax_filing.user.email}")
        @response = get_filing_data
      end

      @filing_data = @response.status == 200 ? @response.data : nil
    end

    def estimation_data
      return @estimation_data if @estimation_data

      @response = get_estimation_data
      if @response.status == 403 || @response.status == 443
        Rails.cache.delete("april-jwt-#{tax_filing.user.email}")
        @response = get_estimation_data
      end

      @estimation_data = @response.status == 200 ? @response.data : nil
    end

    def get_filing_data
      Vault::Client.new.april_data_model_api.post(
        user: tax_filing.user,
        data_model_id: 'FILING',
        data: {
          application_name: 'FILING'
        }
      )
    end

    def get_estimation_data
      Vault::Client.new.april_data_model_api.post(
        user: tax_filing.user,
        data_model_id: 'PAYCHECK_ESTIMATION',
        data: {
          application_name: 'PAYCHECK_ESTIMATION'
        }
      )
    end

    def data_model_list
      @data_model_list ||=
        Vault::Client.new.april_partner_adapter.get(
          resource: '/v2/outgoing/list'
        )
    end

    # unneeded - but this could be helpful if they have more data models
    # we care about
    # def filing_model_id
    #   return @filing_model_id if @filing_model_id

    #   return tax_filing.april_model_id if tax_filing.april_model_id

    #   data_model_id = ''

    #   unless data_model_list.data && data_model_list.data.apis
    #     return nil
    #   end
    #   data_model_list
    #     .data
    #     .apis
    #     .each do |data_model|
    #       if data_model['name'] == 'FILING_DATA_OUT'
    #         data_model_id = data_model['dataModelId']
    #       end
    #     end

    #   tax_filing.update(april_model_id: data_model_id) if data_model_id
    #   @filing_model_id = data_model_id
    # end
  end
end

# {
#   responseMetadata: {
#     'requestId' => '40f9058b-2730-4874-bc7c-9870de710fe4',
#     'userId' => 'kevin+317i2@askzeta.com',
#     'partnerUserId' => '2737',
#     'taxYear' => 2023,
#     'responseTimestamp' => '2023-12-05T18:37:18.283477Z'
#   },
#   userData: {
#     'incomeTaxReturn' => {
#       'form1040' => {
#         'additionalTaxes' => nil,
#         'otherIncomeSchedule1' => nil,
#         'childOrOtherDependentCredits' => nil,
#         'taxesOwedAmount' => nil,
#         'incomeAdjustmentsSchedule1' => nil,
#         'tipIncome' => nil,
#         'nontaxableCombatPay' => nil,
#         'otherPaymentsRefundableCredits' => nil,
#         'socialSecurityBenefitsTaxableAmount' => nil,
#         'capitalGainOrLoss' => 0,
#         'socialSecurityBenefits' => 0,
#         'refundAmountAppliedForward' => nil,
#         'federalWithholding1099' => 0,
#         'independentContractorTotalWages' => nil,
#         'refundAmountOverpaid' => nil,
#         'qualifiedDividends' => nil,
#         'prevEstimatedPayments' => 0,
#         'totalPayments' => nil,
#         'otherTaxes' => nil,
#         'adjustedGrossIncome' => nil,
#         'householdEmployeeWages' => nil,
#         'taxableIncome' => nil,
#         'federalWithholdingOther' => 0,
#         'ordinaryDividends' => 0,
#         'qualifiedBusinessIncomeDeduction' => nil,
#         'standardItemizedDeductions' => nil,
#         'taxExemptInterest' => nil,
#         'totalTax' => nil,
#         'nonRefundableCredits' => nil,
#         'americanOpportunityCredit' => nil,
#         'medicaidWaiverPayments' => nil,
#         'taxableInterest' => 0,
#         'refundAmount' => nil,
#         'taxableDependentCare' => nil,
#         'earnedIncomeCredit' => nil,
#         'totalPaymentsRefundableCredits' => nil,
#         'iraDistributionsTaxableAmount' => 0,
#         'pensionsAnnuitiesTaxableAmount' => 0,
#         'isLumpSumElection' => nil,
#         'otherEarnedIncome' => nil,
#         'baseTax' => nil,
#         'incomeW2' => 0,
#         'totalIncome' => nil,
#         'pensionsAnnuities' => nil,
#         'federalWithholdingW2' => nil,
#         'iraDistributions' => nil,
#         'estimatedTaxPenalty' => nil,
#         'additionalChildTaxCredit' => nil
#       },
#       'schedule1' => {
#         'selfEmployedHealthInsuranceDeduction' => nil,
#         'selfEmployedAndQualifiedPlans' => nil,
#         'iraDeduction' => nil
#       }
#     },
#     'operational' => {
#       'userState' => {
#         'currentSection' => 'About you',
#         'currentlyCalculatedTotalTaxLiability' => 0,
#         'isUserDisqualified' => false,
#         'isAllRequirementsInCurrentSectionComplete' => false,
#         'numberOfCompletedSections' => '1',
#         'currentSectionProgress' => 0.5,
#         'nextUpSection' => 'About your household',
#         'applicationProgress' => 0.05
#       },
#       'applicationMetadata' => {
#         'device' => nil,
#         'platform' => nil,
#         'filingSeasonClosingDate' => '2024-04-15'
#       },
#       'userReturnData' => {
#         'currentlyCalculatedTotalTaxLiability' => 1348,
#         'stateFiledIn' => 'VA',
#         'filingStatus' => nil,
#         'stateUserReturnDetailedInfo' => nil,
#         'isFilingStateTaxes' => true,
#         'appStatus' => 'QUESTIONNAIRE_IN_PROGRESS',
#         'bankAccountUsedInReturn' => {
#           'accountNickname' => nil,
#           'accountType' => nil,
#           'routingNumber' => nil,
#           'accountNumber' => nil
#         },
#         'federalUserReturnDetailedInfo' => {
#           'lastSubmissionDate' => nil,
#           'returnStatus' => 'NOT_FILED',
#           'returnRejectionReason' => nil,
#           'currentlyCalculatedTaxLiability' => 1348,
#           'isRejectionErrorUserFixable' => nil
#         },
#         'isRefundRoutedToPartner' => false
#       }
#     },
#     'primary' => {
#       'basicInfo' => {
#         'isMarriedOnFinalDayOfTaxYear' => true,
#         'firstName' => 'Kevin',
#         'birthDate' => '1985-02-10',
#         'isHaveDependents' => true,
#         'isFilingJointReturn' => true,
#         'lastName' => 'Hopkins',
#         'middleName' => 'L',
#         'homeAddress' => {
#           'country' => nil,
#           'addressLine2' => nil,
#           'city' => 'Strasburg',
#           'state' => 'VA',
#           'addressLine1' => '409 Something St',
#           'zipCode' => '22660'
#         }
#       }
#     }
#   },
#   status: {
#     'code' => 'OK',
#     'httpCode' => 200
#   }
# }
