module Fraud
  class BankCodes
    CODES = {
      BAC: 'account reported closed',
      BIR: 'invalid routing number',
      BIA: 'invalid or suspicious account number',
      DIV: 'invalid driver license format',
      CTL: 'check sequence number is too low',
      OMD: 'dollar amount exceeded max',
      DMI: 'driver license is required but missing',
      PMS: 'phone number is required but missing',
      DBI: 'duplicate bank info processed',
      ANS: 'account number format is suspicious',
      BHC: 'history of account closed',
      BHI: 'history of no acct/invalid acct',
      BHU: 'history of unauthorized',
      BHE: 'history of ineligible trnx',
      BH2: 'history of returns. no current unpaid items',
      BUR: 'account has unpaid returns',
      TWL: 'transaction has been exceeded window limit',
      TDL: 'transaction has been exceeded daily limit',
      OFA: 'OFAC warning or error',
      BMT: 'processing is this abled for merchant account',
      BBL: 'blacklisted routing and account number',
      UPA:
        'customer has unpaid item(s) with at least one item reported as closed account, no account or invalid account number',
      UPT:
        'customer has unpaid item(s) with at least one item reported as reserved, auth revoked, not authorized or item ineligible',
      UPS:
        'customer has recent unpaied return item and the reason for return is suspicious',
      UPH:
        'customer has unpaied return item(s). Returns are not recent but the reason for the return is suspicious',
      UPU:
        'customer has 1 known unpaid item, other history is positive. Account is not known to be closed',
      UPM:
        'customer has multiple unpaid items. Account is not known to be closed',
      PIV: 'invalid telephone number',
      TEX: 'transaction exceeded the limit',
      DTX: 'duplicate transaction detected',
      HAC: 'reported history of account closed',
      HNA: 'reported history of no account in the last 12 months',
      HIA: 'reported history of invalid account number in the last 12 months',
      HRS: 'reported history of reserved in the last 12 months',
      HAR: 'reported history of authorization revoked in the last 12 months',
      NAH: 'reported history of not authorized in the last 12 months',
      HCN:
        'reported history of corporate - not authorized in the last 12 months',
      HII: 'reported history of item ineligible in the last 12 months',
      BHR: 'history of returns',
      NDD: 'possible NON DDA account',
      CNU: 'customer has no unpaid returns. account is not known to be closed',
      CRP:
        'customer has recently paid an item and is no longer has an unpaid debt in the database',
      CLH: 'Customer has no unpaid items with limited positive history',
      CSH: 'Customer has no unpaid items with strong positive history',
      TMB: 'Too many bank accounts are connected',
      NEB: 'Not enough balance for transfer',
      VER: 'Processing Error',
      V59: 'Known debt within 60days',
      V61: 'Known debt more than 60 days ago',
      VMU: 'Customer has a multiple debts history due to NSF or hold on funds',
      VDT: 'Customer has a debt history due to NSF or hold on funds',
      VDP:
        'Customer has a debt history due to NSF or hold on funds but otherwise account has positive history',
      VNO: 'No history in database',
      VPD: 'customer has recently paid off debt',
      VLH:
        'customer has limited positive history (less than 45 days and limited volume)',
      VPH: 'positive history',
      VSH: 'strong positive history',
      VSR: 'strong postive recent history'
    }.with_indifferent_access.freeze

    def self.explanation(code)
      CODES[code] || code
    end
  end
end
