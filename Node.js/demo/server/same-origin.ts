/** Whether a form was sent by a page of this site, browsers send the origin with every form */
export function isSameOrigin(origin: string | undefined, host: string | undefined): boolean {
  return origin === undefined || (URL.canParse(origin) && new URL(origin).host === host);
}
