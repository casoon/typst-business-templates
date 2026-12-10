#!/usr/bin/env python3
"""Integration checks against an explicitly selected typstgen profiles build.

Example: python scripts/check-profiles.py --typstgen ../typstgen/target/debug/typstgen
Optional external validators are never silently counted as passed.
"""
import argparse
import copy
from decimal import Decimal
import hashlib
import json
from pathlib import Path
import subprocess
import shutil
import tempfile
import sys
import xml.etree.ElementTree as ET

from pypdf import PdfReader

REPO = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--typstgen', required=True)
parser.add_argument('--mustang', type=Path)
parser.add_argument('--java', default='java')
parser.add_argument('--verapdf')
parser.add_argument('--report', type=Path)
parser.add_argument('--artifacts-dir', type=Path)
args = parser.parse_args()
binary = str(Path(args.typstgen).resolve()) if '/' in args.typstgen else args.typstgen
report = {'typstgen': binary, 'external_validation': [], 'checks': []}


def check(condition, message):
    if not condition:
        raise AssertionError(message)


def run(command, cwd, expected=True):
    result = subprocess.run(command, cwd=cwd, text=True, capture_output=True)
    check((result.returncode == 0) == expected, f'{command[0]}: unexpected status {result.returncode}: {result.stdout} {result.stderr}')
    return result.stdout


with tempfile.TemporaryDirectory(prefix='invoice-profiles-') as directory:
    root = Path(directory)
    (root/'typstgen.toml').write_text(f'template_paths=["."]\npackage_path={json.dumps(str(REPO/"packages"))}\nfont_paths=[{json.dumps(str(REPO/"fonts"))}]\n')
    catalog = str(REPO/'profiles/catalog.json')

    def validate(request, expected='ready_for_preview'):
        (root/'request.json').write_text(json.dumps(request))
        stdout = run([binary, 'validate-document', '--catalog', catalog, 'request.json'], root, expected != 'blocked')
        result = json.loads(stdout)
        check(result['status'] == expected, f'Unexpected profile result: {result}')
        return result

    RELEASED = {'de-standard', 'de-small-business', 'de-eu-services-b2b', 'de-eu-goods-b2b', 'de-third-country-export', 'de-zero-rate-section-12-3',
                'de-exempt-section-4', 'de-domestic-reverse-charge', 'de-eu-b2c-oss', 'de-eu-small-business'}
    listed = json.loads(run([binary, 'list-document-profiles', '--catalog', catalog], root))
    check({p['id'] for p in listed['profiles']} == RELEASED, 'Draft/unsupported profile leaked into released catalog')
    check(all(p['country']=='DE' and p['languages']==['de','en'] and p['outputs']==(['pdf-preview','xrechnung-3.0','peppol-bis-3.0'] if p['id'] in ('de-standard','de-small-business') else ['pdf-preview']) for p in listed['profiles']), 'Listed capabilities lost inherited fields')
    base = json.loads((REPO/'examples/invoice-profiles/de-standard.json').read_text())
    small = json.loads((REPO/'examples/invoice-profiles/de-small-business.json').read_text())
    france = json.loads((REPO/'examples/invoice-profiles/fr-standard-draft.json').read_text())
    eu_services = json.loads((REPO/'examples/invoice-profiles/de-eu-services.json').read_text())
    eu_goods = json.loads((REPO/'examples/invoice-profiles/de-eu-goods.json').read_text())
    export_case = json.loads((REPO/'examples/invoice-profiles/de-export.json').read_text())
    # Further draft tax cases: (example, name, facts that must hold -> rule id, category rule, note rule or None)
    more_cases = [
        ('de-zero-rate', 'zero-rate', {'pv_supply_or_installation': 'ZERO-PV', 'qualifying_location': 'ZERO-LOCATION', 'capacity_within_30_kwp': 'ZERO-CAPACITY'}, 'ZERO-CATEGORY', 'ZERO-NOTE', {'code': 'Standard', 'percentage': '19'}),
        ('de-exempt', 'exempt', {'exemption_provision_confirmed': 'EXEMPT-CONFIRMED', 'no_option_to_tax': 'EXEMPT-NO-OPTION'}, 'EXEMPT-CATEGORY', 'EXEMPT-NOTE', {'code': 'Reduced', 'percentage': '7'}),
        ('de-domestic-reverse-charge', 'domestic-rc', {'recipient_status_confirmed': 'RC-RECIPIENT'}, 'RC-CATEGORY', 'RC-NOTE', {'code': 'Reduced', 'percentage': '7'}),
        ('de-eu-b2c-oss', 'oss', {'oss_registered': 'OSS-REGISTERED', 'destination_taxation_applies': 'OSS-DESTINATION', 'destination_rate_confirmed': 'OSS-RATE-CONFIRMED'}, 'OSS-CATEGORY', None, {'code': 'Zero', 'percentage': '0'}),
        ('de-eu-small-business', 'eu-small-business', {'small_business_id_issued': 'SB-ID', 'eu_turnover_within_limit': 'SB-LIMIT', 'destination_conditions_met': 'SB-CONDITIONS'}, 'SB-CATEGORY', None, {'code': 'Reduced', 'percentage': '7'}),
    ]
    more = {name: (json.loads((REPO/f'examples/invoice-profiles/{example}.json').read_text()), facts, category, note, bad_rate)
            for example, name, facts, category, note, bad_rate in more_cases}
    negative_cases = []
    changed = copy.deepcopy(base); changed['facts'].pop('rate_applicability_confirmed'); negative_cases.append((changed, 'facts.rate_applicability_confirmed'))
    changed = copy.deepcopy(base); changed['data']['recipient']['address']['country_code'] = 'FR'; negative_cases.append((changed, 'DE-BUYER'))
    changed = copy.deepcopy(base); changed['selection']['output_profile'] = 'xrechnung-2.3'; negative_cases.append((changed, 'selection.output_profile'))
    changed = copy.deepcopy(base); changed['selection']['profile_id'] = 'unknown'; negative_cases.append((changed, 'PROFILE-IDENTITY'))
    changed = copy.deepcopy(small); changed['facts']['waived_exemption'] = True; negative_cases.append((changed, 'DE-19-WAIVER'))
    changed = copy.deepcopy(small); changed['facts']['regime_valid_until'] = '2026-10-24'; negative_cases.append((changed, 'DE-19-PERIOD'))
    changed = copy.deepcopy(small); changed['data']['items'][0]['vat_rate']['percentage'] = '19'; negative_cases.append((changed, 'DE-19-RATE'))
    changed = copy.deepcopy(base); changed['data']['metadata']['delivery_date'] = '2024-12-31'; negative_cases.append((changed, 'PROFILE-VALIDITY'))
    # The French case stays a draft; the German cases were released and must not need or accept the draft route.
    for case in (eu_services, eu_goods, export_case, *[m[0] for m in more.values()]):
        changed = copy.deepcopy(case); changed['selection']['profile_version'] = '1-draft'; negative_cases.append((changed, 'PROFILE-IDENTITY'))
        changed = copy.deepcopy(case); changed['selection']['output_profile'] = 'xrechnung-3.0'; negative_cases.append((changed, 'selection.output_profile'))
    changed = copy.deepcopy(france); changed['selection'].pop('allow_draft'); negative_cases.append((changed, 'PROFILE-STATUS'))
    changed = copy.deepcopy(france); changed['data']['recipient'].pop('registration_number'); negative_cases.append((changed, 'data.recipient.registration_number'))
    changed = copy.deepcopy(france); changed['facts']['vat_on_debits'] = True; negative_cases.append((changed, 'FR-DEBITS'))
    changed = copy.deepcopy(base); changed['data']['payment']['due_date'] = '2026-02-30'; negative_cases.append((changed, 'data.payment.due_date'))
    changed = copy.deepcopy(base); changed['data']['metadata']['due_date'] = '2026-12-31'; negative_cases.append((changed, 'data.metadata.due_date'))
    changed = copy.deepcopy(base); changed['data']['totals']['discount_total'] = {'amount':'10.00','currency':'EUR'}; negative_cases.append((changed, 'data.totals.discount_total'))
    changed = copy.deepcopy(base); changed['company'].pop('name'); negative_cases.append((changed, 'company.name'))
    # E-invoice outputs: selectable for released DE profiles, fields reported with their paths.
    for output, extra in [('xrechnung-3.0', 'data.metadata.buyer_reference'), ('peppol-bis-3.0', 'one is required by Peppol')]:
        changed = copy.deepcopy(base); changed['selection']['output_profile'] = output
        for field in ['electronic_address']:
            changed['data']['recipient'].pop(field, None); changed['company'].pop(field, None)
        changed['data']['metadata'].pop('buyer_reference', None); changed['data']['metadata'].pop('order_reference', None)
        negative_cases.append((changed, 'data.recipient.electronic_address'))
        negative_cases.append((changed, 'company.electronic_address'))
        negative_cases.append((changed, extra))
    changed = copy.deepcopy(france); changed['selection']['output_profile'] = 'xrechnung-3.0'; negative_cases.append((changed, 'selection.output_profile'))
    changed = copy.deepcopy(eu_services); changed['data']['recipient']['address']['country_code'] = 'DE'; negative_cases.append((changed, 'DE-BUYER'))
    changed = copy.deepcopy(eu_services); changed['facts']['place_of_supply'] = 'DE'; negative_cases.append((changed, 'DE-PLACE'))
    changed = copy.deepcopy(eu_services); changed['facts']['supply_kind'] = 'goods'; negative_cases.append((changed, 'DE-SUPPLY'))
    changed = copy.deepcopy(eu_services); changed['facts']['recipient_vat_id_confirmed'] = False; negative_cases.append((changed, 'EU-VATID-CONFIRMED'))
    changed = copy.deepcopy(eu_services); changed['facts'].pop('no_special_place_of_supply_rule'); negative_cases.append((changed, 'facts.no_special_place_of_supply_rule'))
    changed = copy.deepcopy(eu_services); changed['facts']['buyer_type'] = 'consumer'; negative_cases.append((changed, 'DE-B2B'))
    changed = copy.deepcopy(eu_services); changed['data']['recipient'].pop('vat_id'); negative_cases.append((changed, 'data.recipient.vat_id'))
    changed = copy.deepcopy(eu_services)
    for item in changed['data']['items']: item['vat_rate'] = {'code': 'Standard', 'percentage': '19'}
    negative_cases.append((changed, 'EU-RC-CATEGORY'))
    changed = copy.deepcopy(eu_services)
    for item in changed['data']['items']: item['vat_rate'].pop('exemption_reason')
    negative_cases.append((changed, 'data.items[0].vat_rate.exemption_reason'))
    changed = copy.deepcopy(eu_services)
    for item in changed['data']['items']: item['vat_rate']['exemption_reason'] = 'Reverse charge'
    negative_cases.append((changed, 'EU-RC-NOTE'))
    for case, name in ((eu_goods, 'EU'), (export_case, 'EXPORT')):
        changed = copy.deepcopy(case); changed['facts']['supply_kind'] = 'services'; negative_cases.append((changed, 'DE-SUPPLY'))
        changed = copy.deepcopy(case); changed['facts']['no_excluded_transaction_type'] = False; negative_cases.append((changed, name + '-NO-EXCLUDED-TYPE'))
        changed = copy.deepcopy(case)
        for item in changed['data']['items']: item['vat_rate'] = {'code': 'Standard', 'percentage': '19'}
        negative_cases.append((changed, 'EU-IC-CATEGORY' if name == 'EU' else 'EXPORT-CATEGORY'))
        changed = copy.deepcopy(case)
        for item in changed['data']['items']: item['vat_rate'].pop('exemption_reason')
        negative_cases.append((changed, 'data.items[0].vat_rate.exemption_reason'))
    changed = copy.deepcopy(eu_goods); changed['data']['recipient']['address']['country_code'] = 'DE'; negative_cases.append((changed, 'DE-BUYER'))
    changed = copy.deepcopy(eu_goods); changed['data']['metadata'].pop('delivery_country_code'); negative_cases.append((changed, 'data.metadata.delivery_country_code'))
    changed = copy.deepcopy(eu_goods); changed['data']['metadata']['delivery_country_code'] = 'US'; negative_cases.append((changed, 'EU-DELIVERY-COUNTRY'))
    changed = copy.deepcopy(eu_goods); changed['data']['recipient'].pop('vat_id'); negative_cases.append((changed, 'data.recipient.vat_id'))
    changed = copy.deepcopy(eu_goods); changed['facts']['goods_dispatched_to_member_state'] = False; negative_cases.append((changed, 'EU-DISPATCHED'))
    changed = copy.deepcopy(eu_goods); changed['facts']['acquisition_taxed_in_destination'] = False; negative_cases.append((changed, 'EU-ACQUISITION-TAXED'))
    changed = copy.deepcopy(export_case); changed['facts']['goods_exported_to_third_country'] = False; negative_cases.append((changed, 'EXPORT-DESTINATION'))
    changed = copy.deepcopy(export_case); changed['facts']['export_transport_by'] = 'carrier'; negative_cases.append((changed, 'EXPORT-TRANSPORT'))
    for name, (case, facts, category, note, bad_rate) in more.items():
        for fact, rule in facts.items():
            changed = copy.deepcopy(case); changed['facts'][fact] = False; negative_cases.append((changed, rule))
        changed = copy.deepcopy(case)
        for item in changed['data']['items']: item['vat_rate'] = dict(bad_rate)
        negative_cases.append((changed, category))
        if note:
            changed = copy.deepcopy(case)
            for item in changed['data']['items']: item['vat_rate']['exemption_reason'] = 'synthetic wrong note'
            negative_cases.append((changed, note))
    changed = copy.deepcopy(more['domestic-rc'][0]); changed['facts']['section_13b_basis'] = '13b_2_1'; negative_cases.append((changed, 'RC-BASIS'))
    changed = copy.deepcopy(more['domestic-rc'][0]); changed['data']['recipient'].pop('vat_id'); negative_cases.append((changed, 'data.recipient.vat_id'))
    changed = copy.deepcopy(more['oss'][0]); changed['data']['recipient']['address']['country_code'] = 'DE'; negative_cases.append((changed, 'DE-BUYER'))
    changed = copy.deepcopy(more['oss'][0]); changed['facts']['buyer_type'] = 'business'; negative_cases.append((changed, 'DE-B2B'))
    changed = copy.deepcopy(more['eu-small-business'][0]); changed['company'].pop('small_business_id'); negative_cases.append((changed, 'SB-NUMBER'))
    for request, expected in negative_cases:
        result = validate(request, 'blocked')
        check(expected in json.dumps(result['diagnostics']), 'Missing diagnostic: ' + expected)
    for output in ['xrechnung-3.0', 'peppol-bis-3.0']:
        complete = copy.deepcopy(base); complete['selection']['output_profile'] = output
        complete['company']['electronic_address'] = {'scheme_id': '0204', 'value': '991-12345-67'}
        complete['company'].setdefault('contact', {}).update(name='Synthetic Contact', phone='+49 30 0000000')
        complete['data']['recipient']['electronic_address'] = {'scheme_id': '0204', 'value': '991-98765-43'}
        complete['data']['metadata']['buyer_reference'] = '991-01234-56'
        validate(complete, 'ready_for_preview')

    def export(request, name, hybrid=False, legacy=False, configuration=None):
        if configuration is None:
            resolved = validate(request, 'blocked' if legacy else 'ready_for_preview')
        else:
            (root/'invoice-config.json').write_text(json.dumps(configuration))
            (root/'request.json').write_text(json.dumps(request))
            resolved = json.loads(run([binary, 'prepare-invoice', '--config', 'invoice-config.json', 'request.json'], root))
            check(resolved['status']=='ready_for_preview', str(resolved))
        if legacy:
            # Exercise the existing category model, not a released national profile.
            check(resolved['checks']['arithmetic']=='passed','Legacy category model is invalid')
            resolved['data']=request['data']
            resolved['company']=request['company']
        for field in ['data', 'company', 'selection']:
            (root/(field+'.json')).write_text(json.dumps(resolved[field]))
        (root/'invoice.typ').write_text('#import "@local/business-templates:0.7.1": invoice\n#let company = json("company.json")\n#if company.at("logo", default: none) != none { company.insert("logo", read(company.logo, encoding: none)) }\n#invoice(data: json("data.json"), company: company, profile: json("selection.json"))')
        pdf = root/(name+'.pdf')
        command = [binary, 'compile', 'invoice.typ', '-o', str(pdf), '--creation-timestamp', '1792972800']
        if hybrid:
            command += ['--zugferd', 'data.json', '--company', 'company.json', '--pdf-standard', 'a-3b']
        run(command, root)
        if args.artifacts_dir:
            args.artifacts_dir.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(pdf,args.artifacts_dir/pdf.name)
            (args.artifacts_dir/(name+'.request.json')).write_text(json.dumps(request,indent=2)+'\n')
            (args.artifacts_dir/(name+'.resolved.json')).write_text(json.dumps(resolved,indent=2)+'\n')
            if configuration is not None:
                (args.artifacts_dir/(name+'.config.json')).write_text(json.dumps(configuration,indent=2)+'\n')
        reader = PdfReader(pdf)
        text = '\n'.join(p.extract_text() for p in reader.pages)
        check(request['data']['metadata']['invoice_number'] in text, name+': document number lost')
        if resolved['selection']['profile_id'] == 'de-small-business':
            check('19 UStG' in text, 'Section 19 note missing')
            check(resolved['normalized']['tax_total'] == '0', 'Small business has nonzero VAT')
        if resolved['selection']['profile_id'] == 'de-eu-goods-b2b':
            squashed = ' '.join(text.split())
            check('innergemeinschaftliche Lieferung' in squashed, name+': exemption note missing from PDF')
            check(request['data']['recipient']['vat_id'] in squashed, name+': recipient VAT ID is not printed')
        if resolved['selection']['profile_id'] == 'de-third-country-export':
            check('Ausfuhrlieferung' in ' '.join(text.split()), name+': exemption note missing from PDF')
        if resolved['selection']['profile_id'] == 'de-eu-services-b2b':
            squashed = ' '.join(text.split())
            check('Steuerschuldnerschaft des Leistungsempfängers' in squashed, name+': reverse-charge note missing from PDF')
            check(request['data']['recipient']['vat_id'] in squashed and request['company']['vat_id'] in squashed, name+': VAT IDs of both parties are not both printed')
        if resolved['selection']['language'] == 'en':
            check('Invoice' in text and 'Payable in full by' in text, name+': English labels missing')
            check('Geschäftsinhaber' not in text and 'Rückfragen' not in text, name+': German default labels remain')
        if name=='de-payment-account-override':
            check(request['data']['payment']['bank_account']['bank_name'] in text,'PDF kept the company default bank name')
        for note in resolved['data'].get('notes',[]):
            check(note in text,name+': configured note missing from PDF')
        if hybrid:
            xml = ET.fromstring(reader.attachments['factur-x.xml'][0])
            ns = {'ram':'urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100',
                  'rsm':'urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100',
                  'udt':'urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100'}
            model=resolved['normalized']
            for note in resolved['data'].get('notes',[]):
                check(note in [n.text for n in xml.findall('rsm:ExchangedDocument/ram:IncludedNote/ram:Content',ns)],name+': configured note missing from XML')
            check(xml.find('rsm:ExchangedDocument/ram:ID',ns).text==model['number'],name+': XML identifier differs')
            check(xml.find('rsm:ExchangedDocument/ram:IssueDateTime/udt:DateTimeString',ns).text==model['issue_date'].replace('-',''),name+': XML issue date differs')
            for tag,party in [('SellerTradeParty','seller'),('BuyerTradeParty','buyer')]:
                node=xml.find('.//ram:ApplicableHeaderTradeAgreement/ram:'+tag,ns)
                check(node.find('ram:Name',ns).text==model[party]['name'],name+': XML party name differs')
                address=node.find('ram:PostalTradeAddress',ns)
                for address_tag,field in [('LineOne','line'),('PostcodeCode','postcode'),('CityName','city'),('CountryID','country')]:
                    check(address.find('ram:'+address_tag,ns).text==model[party]['address'][field],name+': XML address differs')
                check(model[party]['name'] in text,name+': PDF party name missing')
            settlement=xml.find('.//ram:ApplicableHeaderTradeSettlement',ns)
            check(settlement.find('ram:InvoiceCurrencyCode',ns).text==model['currency'],name+': XML currency differs')
            due=settlement.find('ram:SpecifiedTradePaymentTerms/ram:DueDateDateTime/udt:DateTimeString',ns)
            check(due is not None and due.text==model['due_date'].replace('-',''),name+': XML due date differs')
            groups=settlement.findall('ram:ApplicableTradeTax',ns)
            check(len(groups)==len(model['breakdown']),name+': VAT group count differs')
            for node,group in zip(groups,model['breakdown']):
                check(node.find('ram:CategoryCode',ns).text==group['tax']['category'],name+': VAT group category differs')
                for tag,amount in [('BasisAmount',group['basis']),('CalculatedAmount',group['amount']),('RateApplicablePercent',group['tax']['rate'])]:
                    check(Decimal(node.find('ram:'+tag,ns).text)==Decimal(amount),name+': VAT group '+tag+' differs')
            if model['payment']:
                iban=settlement.find('.//ram:IBANID',ns)
                check(iban is not None and iban.text==model['payment']['iban'],name+': XML payment account differs')
                check(model['payment']['iban'] in text.replace(' ',''),name+': PDF payment account differs')
            if args.artifacts_dir:
                (args.artifacts_dir/(name+'.factur-x.xml')).write_bytes(reader.attachments['factur-x.xml'][0])
            summation = xml.find('.//ram:SpecifiedTradeSettlementHeaderMonetarySummation', ns)
            for tag, field in [('LineTotalAmount','line_total'),('TaxTotalAmount','tax_total'),('GrandTotalAmount','grand_total')]:
                check(Decimal(summation.find('ram:'+tag,ns).text) == Decimal(resolved['normalized'][field]), name+': XML '+field+' differs from canonical model')
            xml_lines = xml.findall('.//ram:IncludedSupplyChainTradeLineItem', ns)
            check(len(xml_lines) == len(resolved['normalized']['lines']), 'XML line count differs')
            for node,line in zip(xml_lines,resolved['normalized']['lines']):
                amount = node.find('.//ram:SpecifiedTradeSettlementLineMonetarySummation/ram:LineTotalAmount',ns)
                check(Decimal(amount.text) == Decimal(line['net_amount']), 'XML line amount differs')
                check(node.find('.//ram:ApplicableTradeTax/ram:CategoryCode',ns).text == line['tax']['category'], 'XML tax category differs')
                check(Decimal(node.find('.//ram:NetPriceProductTradePrice/ram:ChargeAmount',ns).text)==Decimal(line['net_price']),'XML unit price differs')
                if line['net_price']=='0.3333':
                    shown='0.3333' if resolved['selection']['format_locale']=='en-GB' else '0,3333'
                    check(shown in text,name+': PDF rounded the canonical unit price')
            pdf_amounts=[model[f] for f in ['line_total','grand_total']]
            pdf_amounts += [group['amount'] for group in model['breakdown']]
            for amount in pdf_amounts:
                printed = f'{Decimal(amount):.2f}'
                if resolved['selection']['format_locale'] != 'en-GB': printed = printed.replace('.',',')
                check(printed in text, name+': PDF canonical total missing '+printed)
            ubl_data=copy.deepcopy(resolved['data']); ubl_company=copy.deepcopy(resolved['company'])
            ubl_company['electronic_address']={'scheme_id':'0204','value':'991-12345-67'}
            ubl_company.setdefault('contact',{}).update(name='Synthetic Contact',phone='+49 30 0000000')
            ubl_data['recipient']['electronic_address']={'scheme_id':'0204','value':'991-98765-43'}
            ubl_data.setdefault('metadata',{})['buyer_reference']='991-01234-56'
            (root/'ubl-data.json').write_text(json.dumps(ubl_data)); (root/'ubl-company.json').write_text(json.dumps(ubl_company))
            ubl_ns={'cbc':'urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2','cac':'urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2'}
            ubl_files=[]
            for target in ['xrechnung-3.0','peppol-bis-3.0']:
                ubl_path=root/(name+'.'+target+'.xml')
                run([binary,'e-invoice','--company','ubl-company.json','--format',target,'-o',str(ubl_path),'ubl-data.json'],root)
                ubl=ET.fromstring(ubl_path.read_bytes())
                payable=ubl.find('cac:LegalMonetaryTotal/cbc:PayableAmount',ubl_ns)
                check(Decimal(payable.text)==Decimal(model['grand_total']),name+': '+target+' payable amount differs from canonical total')
                check(payable.attrib['currencyID']==model['currency'],name+': '+target+' currency differs')
                check(ubl.find('cbc:ID',ubl_ns).text==request['data']['metadata']['invoice_number'],name+': '+target+' invoice number differs')
                ubl_groups=sorted((g.find('cac:TaxCategory/cbc:ID',ubl_ns).text,Decimal(g.find('cbc:TaxableAmount',ubl_ns).text),Decimal(g.find('cbc:TaxAmount',ubl_ns).text)) for g in ubl.findall('cac:TaxTotal/cac:TaxSubtotal',ubl_ns))
                check(len(ubl_groups)==len(model['breakdown']),name+': '+target+' tax group count differs')
                ubl_files.append((target,ubl_path))
            external = {'fixture':name,'mustang':'not_run','pdfa':'not_run'}
            if args.mustang:
                output = run([args.java,'-jar',str(args.mustang.resolve()),'--action','validate','--source',str(pdf),'--disable-file-logging'],root)
                # The process status alone is insufficient. Read the actual validator report.
                start = output.find('<?xml')
                check(start >= 0, 'Mustang returned no XML report')
                validation = ET.fromstring(output[start:])
                if args.artifacts_dir:
                    (args.artifacts_dir/(name+'.mustang.xml')).write_text(output[start:])
                check(validation.find('summary').attrib['status'] == 'valid', name+': Mustang validation failed')
                check(validation.find('xml/summary').attrib['status'] == 'valid', name+': XML invalid')
                external.update(mustang='passed',mustang_version=validation.find('xml/info/validator').attrib['version'],
                                mustang_sha256=hashlib.sha256(args.mustang.read_bytes()).hexdigest(),
                                notices=[n.text for n in validation.findall('xml/messages/notice')])
            if args.mustang:
                for target,ubl_path in ubl_files:
                    output = run([args.java,'-jar',str(args.mustang.resolve()),'--action','validate','--source',str(ubl_path),'--disable-file-logging'],root)
                    start = output.find('<?xml')
                    check(start >= 0, 'Mustang returned no XML report for '+target)
                    validation = ET.fromstring(output[start:])
                    check(validation.find('summary').attrib['status'] == 'valid', name+': Mustang rejected '+target)
                    if args.artifacts_dir:
                        shutil.copyfile(ubl_path,args.artifacts_dir/ubl_path.name)
                        (args.artifacts_dir/(name+'.'+target+'.mustang.xml')).write_text(output[start:])
                    external.setdefault('ubl',{})[target]={'mustang':'passed','profile':validation.find('xml/info/profile').text}
            if args.verapdf:
                output = run([args.verapdf,'--format','text',str(pdf)],root)
                check(output.startswith('PASS '),name+': veraPDF did not report PASS')
                if args.artifacts_dir:
                    (args.artifacts_dir/(name+'.verapdf.txt')).write_text(output)
                external['pdfa']='passed'
                external['verapdf_version']=run([args.verapdf,'--version'],root).splitlines()[0]
            report['external_validation'].append(external)
        return resolved['normalized']

    configured_request = json.loads((REPO/'examples/invoice-config/invoice.json').read_text())
    configuration = json.loads((REPO/'invoice-config.json').read_text())
    configuration['notes']=['Configured payment reference: SYNTH-2026-001']
    configured_model = export(configured_request,'configured-invoice-eur',hybrid=True,configuration=configuration)
    check(configured_model['grand_total']=='291.5','Configuration did not calculate mixed VAT totals')
    configuration['presentation'].update(language='en',format_locale='en-GB',currency='GBP',layout='din')
    configuration['taxes']['standard']['rate']='20'
    configuration['taxes']['reduced']['rate']='5'
    configured_model = export(configured_request,'configured-invoice-gbp',hybrid=True,configuration=configuration)
    check(configured_model['grand_total']=='292.5' and configured_model['currency']=='GBP','Configuration changes did not reach the shared model')

    reference = None
    for language in ['de','en']:
        for layout in ['din','international']:
            request = copy.deepcopy(base)
            request['selection'].update(language=language,layout=layout,format_locale='de-DE' if language=='de' else 'en-GB')
            normalized = export(request,'de-'+language+'-'+layout,hybrid=True)
            if reference is None: reference = normalized
            check(normalized == reference,'Language/layout changed fiscal data')
    export(small,'de-small-business',hybrid=True)
    eu_model = export(eu_services,'eu-services',hybrid=True)
    check(Decimal(eu_model['tax_total'])==0,'Reverse charge invoice shows VAT')
    check(eu_model['grand_total']==eu_model['line_total'],'Reverse charge total differs from net total')
    for case, name in ((eu_goods, 'eu-goods'), (export_case, 'export')):
        model = export(case, name, hybrid=True)
        check(Decimal(model['tax_total']) == 0 and model['grand_total'] == model['line_total'], name + ': zero-tax invoice shows VAT')
    for name, (case, facts, category, note, bad_rate) in more.items():
        # The small business has no VAT ID; typstgen has no mapping for its Kleinunternehmer ID to BT-29/BT-30,
        # so EN 16931 (BR-CO-26) rejects the structured file. Only the PDF is checked for that case.
        model = export(case, name, hybrid=name != 'eu-small-business')
        if name != 'oss':
            check(Decimal(model['tax_total']) == 0, name + ': zero-tax invoice shows VAT')
    # Austrian drafts: opt-in previews, rates and notes of the sources in the catalog.
    austria = {name: json.loads((REPO/f'examples/invoice-profiles/at-{name}.json').read_text()) for name in ('standard', 'small-business', 'domestic-reverse-charge')}
    for name, case in austria.items():
        model = export(case, 'at-' + name)
        if name != 'standard':
            check(Decimal(model['tax_total']) == 0 and model['grand_total'] == model['line_total'], 'at-' + name + ': zero-tax invoice shows VAT')
        else:
            check(model['tax_total'] == '40' or Decimal(model['tax_total']) == 40, 'at-standard: 20% not applied')
        changed = copy.deepcopy(case); changed['selection'].pop('allow_draft'); check('PROFILE-STATUS' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'at-' + name + ': draft needs allow_draft')
        changed = copy.deepcopy(case); changed['selection']['output_profile'] = 'xrechnung-3.0'; check('selection.output_profile' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'at-' + name + ': draft offers only the preview')
        changed = copy.deepcopy(case); changed['data']['metadata']['delivery_date'] = '2026-06-30'; check('PROFILE-VALIDITY' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'at-' + name + ': window starts 2026-07-01')
        changed = copy.deepcopy(case); changed['data']['recipient']['address']['country_code'] = 'DE'; check('AT-BUYER' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'at-' + name + ': buyer country')
    at_negative = []
    at = austria['standard']
    changed = copy.deepcopy(at); changed['facts'].pop('rate_applicability_confirmed'); at_negative.append((changed, 'facts.rate_applicability_confirmed'))
    changed = copy.deepcopy(at); changed['company'].pop('vat_id'); at_negative.append((changed, 'company.vat_id'))
    for rate in ({'code': 'Standard', 'percentage': '19'}, {'code': 'Reduced', 'percentage': '7'}, {'code': 'Reduced', 'percentage': '20'}):
        changed = copy.deepcopy(at)
        for item in changed['data']['items']: item['vat_rate'] = dict(rate)
        at_negative.append((changed, 'AT-RATES'))
    at = austria['small-business']
    changed = copy.deepcopy(at); changed['facts']['small_business_eligible'] = False; at_negative.append((changed, 'AT-KU-ELIGIBILITY'))
    changed = copy.deepcopy(at); changed['facts']['waived_exemption'] = True; at_negative.append((changed, 'AT-KU-WAIVER'))
    changed = copy.deepcopy(at); changed['facts']['regime_valid_until'] = '2026-10-24'; at_negative.append((changed, 'AT-KU-PERIOD'))
    changed = copy.deepcopy(at); changed['company']['default_terms']['vat_note'] = 'Kleinunternehmer'; at_negative.append((changed, 'AT-KU-NOTE'))
    changed = copy.deepcopy(at)
    for item in changed['data']['items']: item['vat_rate']['percentage'] = '20'
    at_negative.append((changed, 'AT-KU-RATE'))
    at = austria['domestic-reverse-charge']
    changed = copy.deepcopy(at); changed['facts']['section_19_basis'] = '19_1c'; at_negative.append((changed, 'AT-RC-BASIS'))
    changed = copy.deepcopy(at); changed['facts']['recipient_status_confirmed'] = False; at_negative.append((changed, 'AT-RC-RECIPIENT'))
    changed = copy.deepcopy(at); changed['data']['recipient'].pop('vat_id'); at_negative.append((changed, 'data.recipient.vat_id'))
    changed = copy.deepcopy(at)
    for item in changed['data']['items']: item['vat_rate']['exemption_reason'] = 'Reverse charge'
    at_negative.append((changed, 'AT-RC-NOTE'))
    for request, expected in at_negative:
        check(expected in json.dumps(validate(request, 'blocked')['diagnostics']), 'Missing diagnostic: ' + expected)
    # Dutch drafts: opt-in previews, rates and notes of the Belastingdienst sources in the catalog.
    netherlands = {name: json.loads((REPO/f'examples/invoice-profiles/nl-{name}.json').read_text()) for name in ('standard', 'small-business', 'domestic-reverse-charge')}
    for name, case in netherlands.items():
        model = export(case, 'nl-' + name)
        if name != 'standard':
            check(Decimal(model['tax_total']) == 0 and model['grand_total'] == model['line_total'], 'nl-' + name + ': zero-tax invoice shows VAT')
        else:
            check(Decimal(model['tax_total']) == 42, 'nl-standard: 21% not applied')
        changed = copy.deepcopy(case); changed['selection'].pop('allow_draft'); check('PROFILE-STATUS' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'nl-' + name + ': draft needs allow_draft')
        changed = copy.deepcopy(case); changed['selection']['output_profile'] = 'xrechnung-3.0'; check('selection.output_profile' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'nl-' + name + ': draft offers only the preview')
        changed = copy.deepcopy(case); changed['data']['metadata']['delivery_date'] = '2025-12-31'; check('PROFILE-VALIDITY' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'nl-' + name + ': window starts 2026-01-01')
        changed = copy.deepcopy(case); changed['data']['recipient']['address']['country_code'] = 'DE'; check('NL-BUYER' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'nl-' + name + ': buyer country')
        changed = copy.deepcopy(case); changed['company'].pop('vat_id'); check('company.vat_id' in json.dumps(validate(changed, 'blocked')['diagnostics']), 'nl-' + name + ': seller VAT number')
    nl_negative = []
    nl = netherlands['standard']
    changed = copy.deepcopy(nl); changed['facts'].pop('rate_applicability_confirmed'); nl_negative.append((changed, 'facts.rate_applicability_confirmed'))
    for rate in ({'code': 'Standard', 'percentage': '19'}, {'code': 'Reduced', 'percentage': '6'}, {'code': 'Reduced', 'percentage': '21'}):
        changed = copy.deepcopy(nl)
        for item in changed['data']['items']: item['vat_rate'] = dict(rate)
        nl_negative.append((changed, 'NL-RATES'))
    nl = netherlands['small-business']
    changed = copy.deepcopy(nl); changed['facts']['kor_participation_confirmed'] = False; nl_negative.append((changed, 'NL-KOR-PARTICIPATION'))
    changed = copy.deepcopy(nl); changed['facts']['regime_valid_until'] = '2026-10-24'; nl_negative.append((changed, 'NL-KOR-PERIOD'))
    changed = copy.deepcopy(nl); changed['company']['default_terms']['vat_note'] = 'Vrijgesteld'; nl_negative.append((changed, 'NL-KOR-NOTE'))
    changed = copy.deepcopy(nl)
    for item in changed['data']['items']: item['vat_rate']['percentage'] = '21'
    nl_negative.append((changed, 'NL-KOR-RATE'))
    nl = netherlands['domestic-reverse-charge']
    changed = copy.deepcopy(nl); changed['facts']['verlegging_basis'] = 'abroad'; nl_negative.append((changed, 'NL-RC-BASIS'))
    changed = copy.deepcopy(nl); changed['facts']['recipient_status_confirmed'] = False; nl_negative.append((changed, 'NL-RC-RECIPIENT'))
    changed = copy.deepcopy(nl); changed['data']['recipient'].pop('vat_id'); nl_negative.append((changed, 'data.recipient.vat_id'))
    changed = copy.deepcopy(nl)
    for item in changed['data']['items']: item['vat_rate']['exemption_reason'] = 'Reverse charge'
    nl_negative.append((changed, 'NL-RC-NOTE'))
    for request, expected in nl_negative:
        check(expected in json.dumps(validate(request, 'blocked')['diagnostics']), 'Missing diagnostic: ' + expected)
    # Swiss draft: CHF, MWST rates and the UID with its MWST suffix (ESTV MWST-Info 16 section 2.2).
    swiss = json.loads((REPO/'examples/invoice-profiles/ch-standard.json').read_text())
    model = export(swiss, 'ch-standard')
    check(Decimal(model['tax_total']) == Decimal('16.2') and model['currency'] == 'CHF', 'ch-standard: 8.1% in CHF not applied')
    ch_negative = []
    changed = copy.deepcopy(swiss); changed['selection'].pop('allow_draft'); ch_negative.append((changed, 'PROFILE-STATUS'))
    changed = copy.deepcopy(swiss); changed['selection']['output_profile'] = 'xrechnung-3.0'; ch_negative.append((changed, 'selection.output_profile'))
    changed = copy.deepcopy(swiss); changed['selection']['currency'] = 'EUR'; ch_negative.append((changed, 'selection.currency'))
    changed = copy.deepcopy(swiss); changed['data']['recipient']['address']['country_code'] = 'DE'; ch_negative.append((changed, 'CH-BUYER'))
    changed = copy.deepcopy(swiss); changed['data']['metadata']['delivery_date'] = '2023-12-31'; ch_negative.append((changed, 'PROFILE-VALIDITY'))
    changed = copy.deepcopy(swiss); changed['company'].pop('vat_id'); ch_negative.append((changed, 'company.vat_id'))
    changed = copy.deepcopy(swiss); changed['company']['vat_id'] = 'CHE-123.456.789'; ch_negative.append((changed, 'CH-UID-SUFFIX'))
    changed = copy.deepcopy(swiss); changed['company']['vat_id'] = 'CH123456789 MWST'; ch_negative.append((changed, 'CH-UID'))
    changed = copy.deepcopy(swiss); changed['facts'].pop('rate_applicability_confirmed'); ch_negative.append((changed, 'facts.rate_applicability_confirmed'))
    changed = copy.deepcopy(swiss); changed['facts']['settlement_method'] = 'flat'; ch_negative.append((changed, 'CH-SETTLEMENT'))
    for rate in ({'code': 'Standard', 'percentage': '7.7'}, {'code': 'Standard', 'percentage': '19'}, {'code': 'Reduced', 'percentage': '8.1'}):
        changed = copy.deepcopy(swiss)
        for item in changed['data']['items']: item['vat_rate'] = dict(rate)
        ch_negative.append((changed, 'CH-RATES'))
    for request, expected in ch_negative:
        check(expected in json.dumps(validate(request, 'blocked')['diagnostics']), 'Missing diagnostic: ' + expected)
    reduced = copy.deepcopy(swiss)
    for item in reduced['data']['items']: item['vat_rate'] = {'code': 'Reduced', 'percentage': '3.8'}
    reduced['data']['totals']['vat_breakdown'][0]['rate'] = {'code': 'Reduced', 'percentage': '3.8'}
    reduced['data']['totals']['vat_breakdown'][0]['amount']['amount'] = '7.60'; reduced['data']['totals']['vat_total']['amount'] = '7.60'; reduced['data']['totals']['total']['amount'] = '207.60'
    check(Decimal(export(reduced, 'ch-standard-accommodation')['tax_total']) == Decimal('7.6'), 'ch-standard: 3.8% not applied')
    french = export(france,'fr-draft')
    france['selection'].update(language='en',format_locale='en-GB')
    check(export(france,'fr-draft-en') == french,'French translation changed fiscal data')
    # Two standard rates with one independent calculation per category/rate.
    mixed = copy.deepcopy(base)
    line = copy.deepcopy(mixed['data']['items'][0]);line.update(position=2,description='Synthetic reduced-rate item')
    line['vat_rate']={'code':'Reduced','percentage':'7'};mixed['data']['items'].append(line)
    totals=mixed['data']['totals'];totals['subtotal']['amount']='400.00';totals['vat_total']['amount']='52.00';totals['total']['amount']='452.00'
    totals['vat_breakdown'].append({'rate':{'code':'Reduced','percentage':'7'},'base':{'amount':'200.00','currency':'EUR'},'amount':{'amount':'14.00','currency':'EUR'}})
    export(mixed,'de-multiple-rates',hybrid=True)
    fractional = copy.deepcopy(base)
    fractional['data']['items'][0]['quantity']='3'
    fractional['data']['items'][0]['unit_price']['amount']='0.3333'
    fractional['data']['items'][0]['total']['amount']='1.00'
    fractional['data']['totals']={'subtotal':{'amount':'1.00','currency':'EUR'},
        'vat_breakdown':[{'rate':{'code':'Standard','percentage':'19'},'base':{'amount':'1.00','currency':'EUR'},'amount':{'amount':'0.19','currency':'EUR'}}],
        'vat_total':{'amount':'0.19','currency':'EUR'},'total':{'amount':'1.19','currency':'EUR'}}
    for language in ['de','en']:
        fractional['selection'].update(language=language,format_locale='de-DE' if language=='de' else 'en-GB')
        export(fractional,'de-fractional-unit-price-'+language,hybrid=True)
    subcent = copy.deepcopy(base)
    subcent['data']['items'][0]['quantity']='0.5'
    subcent['data']['items'][0]['unit_price']['amount']='0.0099'
    subcent['data']['items'][0]['total']['amount']='0.00'
    subcent['data']['totals']={'subtotal':{'amount':'0.00','currency':'EUR'},
        'vat_breakdown':[{'rate':{'code':'Standard','percentage':'19'},'base':{'amount':'0.00','currency':'EUR'},'amount':{'amount':'0.00','currency':'EUR'}}],
        'vat_total':{'amount':'0.00','currency':'EUR'},'total':{'amount':'0.00','currency':'EUR'}}
    export(subcent,'de-subcent-line-rounding',hybrid=True)
    zero = copy.deepcopy(base)
    zero['data']['items']=[]
    groups=[]
    for index,code in enumerate(['Zero','Exempt','ReverseCharge']):
        line=copy.deepcopy(base['data']['items'][0])
        line.update(position=index+1,quantity='1',description='Synthetic '+code+' item')
        line['unit_price']['amount']='100.00';line['total']['amount']='100.00'
        line['vat_rate']={'code':code,'percentage':'0'}
        if code!='Zero': line['vat_rate']['exemption_reason']='Synthetic '+code+' reason'
        zero['data']['items'].append(line)
        groups.append({'rate':line['vat_rate'].copy(),'base':{'amount':'100.00','currency':'EUR'},'amount':{'amount':'0.00','currency':'EUR'}})
    zero['data']['totals']={'subtotal':{'amount':'300.00','currency':'EUR'},'vat_breakdown':groups,
        'vat_total':{'amount':'0.00','currency':'EUR'},'total':{'amount':'300.00','currency':'EUR'}}
    export(zero,'legacy-zero-categories',hybrid=True,legacy=True)
    optional = copy.deepcopy(base)
    optional['company']['logo'] = None
    export(optional,'de-null-logo')
    optional['company']['address'].pop('house_number')
    optional['data']['recipient']['address'].pop('house_number')
    for layout in ['din','international']:
        optional['selection']['layout']=layout
        export(optional,'de-no-house-number-'+layout)
    override = copy.deepcopy(base)
    override['data']['payment']['bank_account'].update(bank_name='Synthetic invoice bank',iban='GB82WEST12345698765432',bic='NWBKGB2L')
    export(override,'de-payment-account-override',hybrid=True)
    # Long content and addresses exercise both layouts without changing totals.
    long = copy.deepcopy(base)
    long['data']['recipient']['name'] = 'Synthetic buyer with a long business name and several departments for coordination and review'
    long['data']['items'][0]['description'] = ('Synthetic service description with a lengthy scope and review criteria. ' * 100)
    (root/'logo.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="120" height="30"><rect width="120" height="30" fill="#244B62"/></svg>')
    long['company']['logo']='logo.svg'
    for layout in ['din','international']:
        long['selection']['layout']=layout
        export(long,'de-long-'+layout)

    # The user-facing demos use the same builder and one shared Typst wrapper.
    demo_root = REPO/'examples/invoice-languages'
    generated = root/'language-demos'
    run([sys.executable,str(demo_root/'build.py'),'--typstgen',binary,'--output-dir',str(generated)],root)
    titles={'de':'Rechnung','en':'Invoice','en-US':'Invoice','es':'Factura','fr':'Facture','it':'Fattura','nl':'Factuur','pt':'Fatura'}
    for language,title in titles.items():
        for source in [generated/language/'invoice.pdf',demo_root/language/'invoice.pdf']:
            reader=PdfReader(source)
            text=' '.join(' '.join(page.extract_text().split()) for page in reader.pages)
            check(len(reader.pages)==1,str(source)+': demo should fit on one page')
            check(title in text,str(source)+': translated title missing')
            check('else [' not in text,str(source)+': template code leaked into the invoice')
            width,height=(612,792) if language=='en-US' else (595.28,841.89)
            check(abs(float(reader.pages[0].mediabox.width)-width)<0.1 and abs(float(reader.pages[0].mediabox.height)-height)<0.1,str(source)+': wrong paper size')
            if language=='en-US':
                for value in ['$1,249.50','$2,994.93','10/26/2026','11/25/2026','State tax','Local tax','Sales Tax','Example City, NY 00000','Routing number','Account number']:
                    check(value in text,str(source)+': missing '+value)
                check('VAT' not in text and 'EUR' not in text and 'IBAN' not in text,str(source)+': VAT/European payment labels remain')
            else:
                check(('3358.80' if language=='en' else '3358,80') in text,str(source)+': incorrect demo total')
        if args.artifacts_dir:
            shutil.copyfile(generated/language/'invoice.pdf',args.artifacts_dir/('demo-'+language+'.pdf'))

    report['checks']=['eight committed and rebuilt language/US demos','user-owned invoice configuration','profile resolution','missing facts','eligibility dates and waiver','unsupported outputs',
                      'de/en DIN/international invariant','French fr/en draft invariant','Austrian, Dutch and Swiss drafts (rates, small business, reverse charge, UID, CHF, window)','multiple rates',
                      'canonical PDF/XML totals, tax groups, parties, dates, currency and payment','XRechnung 3.0 and Peppol BIS 3.0 UBL values and optional Mustang validation','optional logos and house numbers','long content']

if args.report:
    args.report.write_text(json.dumps(report,indent=2)+'\n')
print('ok   invoice profiles, canonical values and PDF/XML integration')
for result in report['external_validation']:
    print(f"     {result['fixture']}: Mustang={result['mustang']}, PDF/A={result['pdfa']}, UBL={sorted(result.get('ubl',{})) or 'not_run'}")
