___TERMS_OF_SERVICE___

By creating or modifying this file you agree to Google Tag Manager's Community
Template Gallery Developer Terms of Service available at
https://developers.google.com/tag-manager/gallery-tos (or such other URL as
Google may provide), as modified from time to time.


___INFO___

{
  "type": "TAG",
  "id": "cvt_temp_public_id",
  "version": 1,
  "securityGroups": [],
  "displayName": "Safty Consent Banner (Consent Mode v2)",
  "categories": [
    "UTILITY",
    "TAG_MANAGEMENT"
  ],
  "brand": {
    "id": "brand_safty",
    "displayName": "Safty",
    "thumbnail": ""
  },
  "description": "Sets Google Consent Mode v2 to denied by default, loads the Safty cookie banner for your site key and passes the visitor's answer to Google. Fire it on the Consent Initialization - All Pages trigger.",
  "containerContexts": [
    "WEB"
  ]
}


___TEMPLATE_PARAMETERS___

[
  {
    "type": "TEXT",
    "name": "siteKey",
    "displayName": "Site key (from app.safty.eu → Install)",
    "simpleValueType": true,
    "help": "The key in your banner address: https://cdn.safty.eu/c/<b>KEY</b>.js",
    "valueValidators": [
      {
        "type": "NON_EMPTY"
      },
      {
        "type": "REGEX",
        "args": [
          "^[a-zA-Z0-9_-]{1,64}$"
        ]
      }
    ]
  },
  {
    "type": "TEXT",
    "name": "waitForUpdate",
    "displayName": "Wait for update (ms)",
    "simpleValueType": true,
    "defaultValue": "500",
    "help": "How long Google tags wait for the banner before sending in the denied state. The banner loads after GTM, so keep at least 500.",
    "valueValidators": [
      {
        "type": "POSITIVE_NUMBER"
      }
    ]
  },
  {
    "type": "TEXT",
    "name": "regions",
    "displayName": "Regions (optional, ISO 3166-2, comma separated)",
    "simpleValueType": true,
    "help": "Leave empty to apply the denied default everywhere. Example: PL,DE,FR. Outside the listed regions Google tags get no default from this tag."
  },
  {
    "type": "CHECKBOX",
    "name": "urlPassthrough",
    "checkboxText": "URL passthrough (keep ad click identifiers in internal links while consent is denied)",
    "simpleValueType": true,
    "defaultValue": true,
    "help": "Match the setting in app.safty.eu → Consent → Google Consent Mode."
  },
  {
    "type": "CHECKBOX",
    "name": "adsDataRedaction",
    "checkboxText": "Ads data redaction (drop ad click identifiers while ad_storage is denied)",
    "simpleValueType": true,
    "defaultValue": true
  }
]


___SANDBOXED_JS_FOR_WEB_TEMPLATE___

/*
 * Safty consent banner for Google Tag Manager.
 *
 * ORDER: the denied default is set FIRST and synchronously, before the banner is
 * requested, so every Google tag in this container starts from "denied".
 *
 * NO SECOND COPY OF THE MAPPING. Which Google signal follows which banner category is
 * decided in one place, the banner runtime (`SaftyConsent.googleConsent()`). This tag only
 * passes that answer on with updateConsentState.
 */
const setDefaultConsentState = require('setDefaultConsentState');
const updateConsentState = require('updateConsentState');
const gtagSet = require('gtagSet');
const injectScript = require('injectScript');
const callInWindow = require('callInWindow');
const copyFromWindow = require('copyFromWindow');
const encodeUriComponent = require('encodeUriComponent');
const makeNumber = require('makeNumber');
const makeString = require('makeString');
const getType = require('getType');
const logToConsole = require('logToConsole');

const SIGNALS = [
  'ad_storage',
  'ad_user_data',
  'ad_personalization',
  'analytics_storage',
  'functionality_storage',
  'personalization_storage',
  'security_storage'
];
const CATEGORIES = ['functional', 'preferences', 'analytics', 'performance', 'marketing'];

const defaults = {
  ad_storage: 'denied',
  ad_user_data: 'denied',
  ad_personalization: 'denied',
  analytics_storage: 'denied',
  functionality_storage: 'denied',
  personalization_storage: 'denied',
  security_storage: 'granted',
  wait_for_update: makeNumber(data.waitForUpdate) > 0 ? makeNumber(data.waitForUpdate) : 500
};
const regions = [];
makeString(data.regions || '').split(',').forEach(function (part) {
  const code = part.trim().toUpperCase();
  if (code) regions.push(code);
});
if (regions.length > 0) defaults.region = regions;

setDefaultConsentState(defaults);
gtagSet({
  ads_data_redaction: data.adsDataRedaction !== false,
  url_passthrough: data.urlPassthrough === true
});

/* Only values Google accepts are passed on; anything else is left out. */
function passOn() {
  const signals = callInWindow('SaftyConsent.googleConsent');
  if (getType(signals) !== 'object') return;
  const next = {};
  SIGNALS.forEach(function (name) {
    if (signals[name] === 'granted' || signals[name] === 'denied') next[name] = signals[name];
  });
  updateConsentState(next);
}

/* A visitor who answered on an earlier page: some category is no longer "unknown". */
function answered() {
  const state = callInWindow('SaftyConsent.getState');
  if (getType(state) !== 'object') return false;
  return CATEGORIES.some(function (category) {
    return state[category] === 'granted' || state[category] === 'denied';
  });
}

/*
 * ONLY AN ANSWER IS PASSED ON. The runtime calls its `on('change')` listeners when the banner
 * becomes ready too, before anybody has answered (measured in Chromium, 05.11.2026). An update
 * sent then would carry the right values - all denied - but it would end Google's
 * wait_for_update early for nothing.
 */
function onAnswer() {
  if (answered()) passOn();
}

function onLoaded() {
  if (getType(copyFromWindow('SaftyConsent')) !== 'object') {
    logToConsole('Safty: the banner did not start for key ' + data.siteKey);
    data.gtmOnFailure();
    return;
  }
  onAnswer();
  callInWindow('SaftyConsent.on', 'change', onAnswer);
  data.gtmOnSuccess();
}

/*
 * The banner may already be on the page from a <script> tag in <head> (the recommended
 * setup: there it can hold trackers back from the first byte). Then nothing is injected
 * and this tag only connects the answers to Consent Mode.
 */
if (getType(copyFromWindow('SaftyConsent')) === 'object') {
  onLoaded();
} else {
  const url = 'https://cdn.safty.eu/c/' + encodeUriComponent(makeString(data.siteKey)) + '.js';
  injectScript(url, onLoaded, function () {
    logToConsole('Safty: could not load ' + url);
    data.gtmOnFailure();
  }, url);
}


___WEB_PERMISSIONS___

[
  {
    "instance": {
      "key": {
        "publicId": "access_consent",
        "versionId": "1"
      },
      "param": [
        {
          "key": "consentTypes",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "ad_storage" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "ad_user_data" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "ad_personalization" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "analytics_storage" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "functionality_storage" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "personalization_storage" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "consentType" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" }
                ],
                "mapValue": [
                  { "type": 1, "string": "security_storage" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "write_data_layer",
        "versionId": "1"
      },
      "param": [
        {
          "key": "keyPatterns",
          "value": {
            "type": 2,
            "listItem": [
              { "type": 1, "string": "ads_data_redaction" },
              { "type": 1, "string": "url_passthrough" }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "inject_script",
        "versionId": "1"
      },
      "param": [
        {
          "key": "urls",
          "value": {
            "type": 2,
            "listItem": [
              { "type": 1, "string": "https://cdn.safty.eu/c/*" }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "access_globals",
        "versionId": "1"
      },
      "param": [
        {
          "key": "keys",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "key" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" },
                  { "type": 1, "string": "execute" }
                ],
                "mapValue": [
                  { "type": 1, "string": "SaftyConsent" },
                  { "type": 8, "boolean": true },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": false }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "key" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" },
                  { "type": 1, "string": "execute" }
                ],
                "mapValue": [
                  { "type": 1, "string": "SaftyConsent.getState" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "key" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" },
                  { "type": 1, "string": "execute" }
                ],
                "mapValue": [
                  { "type": 1, "string": "SaftyConsent.googleConsent" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  { "type": 1, "string": "key" },
                  { "type": 1, "string": "read" },
                  { "type": 1, "string": "write" },
                  { "type": 1, "string": "execute" }
                ],
                "mapValue": [
                  { "type": 1, "string": "SaftyConsent.on" },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": false },
                  { "type": 8, "boolean": true }
                ]
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "logging",
        "versionId": "1"
      },
      "param": [
        {
          "key": "environments",
          "value": {
            "type": 1,
            "string": "debug"
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  }
]


___TESTS___

scenarios:
- name: Denied default is set before the banner is requested
  code: |-
    const order = [];
    mock('setDefaultConsentState', function () { order.push('default'); });
    mock('injectScript', function () { order.push('inject'); });
    runCode(mockData);
    assertThat(order).isEqualTo(['default', 'inject']);
    assertApi('setDefaultConsentState').wasCalledWith({
      ad_storage: 'denied',
      ad_user_data: 'denied',
      ad_personalization: 'denied',
      analytics_storage: 'denied',
      functionality_storage: 'denied',
      personalization_storage: 'denied',
      security_storage: 'granted',
      wait_for_update: 500
    });
- name: Banner address is built from the site key
  code: |-
    let seen;
    mock('injectScript', function (url, onSuccess, onFailure, cacheToken) { seen = [url, cacheToken]; });
    runCode(mockData);
    assertThat(seen).isEqualTo(['https://cdn.safty.eu/c/abc_123-X.js', 'https://cdn.safty.eu/c/abc_123-X.js']);
- name: Regions are trimmed, upper-cased and passed on
  code: |-
    mockData.regions = ' pl, de ,,fr';
    runCode(mockData);
    assertApi('setDefaultConsentState').wasCalledWith({
      ad_storage: 'denied',
      ad_user_data: 'denied',
      ad_personalization: 'denied',
      analytics_storage: 'denied',
      functionality_storage: 'denied',
      personalization_storage: 'denied',
      security_storage: 'granted',
      wait_for_update: 500,
      region: ['PL', 'DE', 'FR']
    });
- name: Passthrough and redaction follow the checkboxes
  code: |-
    mockData.urlPassthrough = false;
    runCode(mockData);
    assertApi('gtagSet').wasCalledWith({ ads_data_redaction: true, url_passthrough: false });
- name: First visit - nothing is updated until the visitor answers
  code: |-
    let listener;
    const state = { necessary: 'granted', functional: 'unknown', preferences: 'unknown', analytics: 'unknown', performance: 'unknown', marketing: 'unknown' };
    mock('copyFromWindow', function (key) { return key === 'SaftyConsent' ? (calls.injected ? {} : undefined) : undefined; });
    mock('injectScript', function (url, onSuccess) { calls.injected = true; onSuccess(); });
    mock('callInWindow', function (path, a, b) {
      if (path === 'SaftyConsent.getState') return state;
      if (path === 'SaftyConsent.on') listener = b;
      if (path === 'SaftyConsent.googleConsent') return { ad_storage: 'granted', ad_user_data: 'granted', ad_personalization: 'granted', analytics_storage: 'granted', functionality_storage: 'denied', personalization_storage: 'denied', security_storage: 'granted' };
    });
    runCode(mockData);
    assertApi('updateConsentState').wasNotCalled();
    assertApi('gtmOnSuccess').wasCalled();
    state.analytics = 'granted';
    state.marketing = 'granted';
    listener();
    assertApi('updateConsentState').wasCalledWith({ ad_storage: 'granted', ad_user_data: 'granted', ad_personalization: 'granted', analytics_storage: 'granted', functionality_storage: 'denied', personalization_storage: 'denied', security_storage: 'granted' });
- name: The banner becoming ready is not an answer
  code: |-
    let listener;
    const state = { necessary: 'granted', functional: 'unknown', preferences: 'unknown', analytics: 'unknown', performance: 'unknown', marketing: 'unknown' };
    mock('copyFromWindow', function (key) { return key === 'SaftyConsent' ? {} : undefined; });
    mock('callInWindow', function (path, a, b) {
      if (path === 'SaftyConsent.getState') return state;
      if (path === 'SaftyConsent.on') listener = b;
      if (path === 'SaftyConsent.googleConsent') return { ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied', analytics_storage: 'denied', functionality_storage: 'denied', personalization_storage: 'denied', security_storage: 'granted' };
    });
    runCode(mockData);
    listener();
    assertApi('updateConsentState').wasNotCalled();
    state.marketing = 'denied';
    listener();
    assertApi('updateConsentState').wasCalled();
- name: Returning visitor - the stored answer goes to Google at once
  code: |-
    mock('copyFromWindow', function (key) { return key === 'SaftyConsent' ? {} : undefined; });
    mock('callInWindow', function (path) {
      if (path === 'SaftyConsent.getState') return { necessary: 'granted', functional: 'unknown', preferences: 'unknown', analytics: 'denied', performance: 'unknown', marketing: 'denied' };
      if (path === 'SaftyConsent.googleConsent') return { ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied', analytics_storage: 'denied', functionality_storage: 'yes', personalization_storage: 'denied', security_storage: 'granted', bogus: 'granted' };
    });
    runCode(mockData);
    assertApi('injectScript').wasNotCalled();
    assertApi('updateConsentState').wasCalledWith({ ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied', analytics_storage: 'denied', personalization_storage: 'denied', security_storage: 'granted' });
- name: Banner that fails to load fails the tag
  code: |-
    mock('injectScript', function (url, onSuccess, onFailure) { onFailure(); });
    runCode(mockData);
    assertApi('gtmOnFailure').wasCalled();
    assertApi('updateConsentState').wasNotCalled();
setup: |-
  const mockData = {
    siteKey: 'abc_123-X',
    waitForUpdate: '500',
    regions: '',
    urlPassthrough: true,
    adsDataRedaction: true
  };
  const calls = {};


___NOTES___

Created on 05.11.2026. Source and tests: https://github.com/kubajuncewicz/safty-gtm-template (see README.md).
