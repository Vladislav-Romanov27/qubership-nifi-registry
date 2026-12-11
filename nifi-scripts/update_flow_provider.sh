#!/bin/sh -e
# Copyright 2020-2025 NetCracker Technology Corporation
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# shellcheck source=/dev/null
. /opt/nifi-registry/scripts/logging_api.sh

providers_file=${NIFI_REGISTRY_HOME}/conf/providers.xml
property_xpath='/providers/flowPersistenceProvider'

add_property() {
    property_name=$1
    property_value=$2
    property_node="${property_xpath}/property[@name='${property_name}']"

    if [ -n "${property_value}" ]; then
        if ! xmlstarlet sel -Q -t -c "${property_node}" "${providers_file}"; then
            xmlstarlet ed --inplace --subnode "${property_xpath}" --type elem -n property \
                -i \$prev --type attr -n name -v "${property_name}" \
                "${providers_file}"
        fi
        xmlstarlet ed --inplace -u "${property_node}" -v "${property_value}" "${providers_file}"
    fi
}

info "Setting flow provider configuration: Flow Storage Directory = ${NIFI_REGISTRY_FLOW_STORAGE_DIR:-./flow_storage}"
sed -i -E "s|^(.*)<property name=\"Flow Storage Directory\">(.*)</property>(.*)|\1<property name=\"Flow Storage Directory\">${NIFI_REGISTRY_FLOW_STORAGE_DIR:-./flow_storage}</property>\3|" "${providers_file}"

case ${NIFI_REGISTRY_FLOW_PROVIDER} in
    file)
        info "Using default provider = org.apache.nifi.registry.provider.flow.FileSystemFlowPersistenceProvider"
        ;;
    database)
        sed -i -E "s|^(.*)<class>org.apache.nifi.registry.provider.flow.FileSystemFlowPersistenceProvider</class>(.*)|\1<class>org.apache.nifi.registry.provider.flow.DatabaseFlowPersistenceProvider</class>\2|" "${providers_file}"
        ;;
    git)
        xmlstarlet ed --inplace -u "${property_xpath}/class" -v "org.apache.nifi.registry.provider.flow.git.GitFlowPersistenceProvider" "${providers_file}"
        add_property "Remote To Push" "${NIFI_REGISTRY_GIT_REMOTE:-}"
        add_property "Remote Access User" "${NIFI_REGISTRY_GIT_USER:-}"
        add_property "Remote Access Password" "${NIFI_REGISTRY_GIT_PASSWORD:-}"
        add_property "Remote Clone Repository" "${NIFI_REGISTRY_GIT_REPO:-}"
        ;;
esac
