import { v7 as uuidv7, validate, version } from 'uuid';

/** Time-ordered UUID v7 — the default for every primary key. */
export const newId = () => uuidv7();

/** True for any RFC 4122 / 9562 UUID (clients may send v4 or v7). */
export const isUuid = (value) => typeof value === 'string' && validate(value) && [4, 7].includes(version(value));
